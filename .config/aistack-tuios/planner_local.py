import hashlib
import json
import os
import subprocess

try:
    from ai_dev_config import get as _cfg
except ImportError:  # helper not on sys.path, keep the literal
    def _cfg(name, default=None, file="gateway.env"): return default


def claude_available(timeout: int = 20, runner: callable = subprocess.run) -> tuple[bool, str]:
    """
    Check if Claude is available.
    
    Returns:
        Tuple[bool, str]: (ok, why) where ok is True if Claude is available
        and why is a description of the result.
    """
    try:
        result = runner(
            ['claude', '-p', 'Reply with the single word ok.', '--model', 'haiku', '--no-session-persistence', '--output-format', 'text'],
            capture_output=True,
            text=True,
            timeout=timeout,
            stdin=subprocess.DEVNULL,
            check=False
        )
        
        if result.returncode == 0 and result.stdout.strip():
            return (True, "")
        else:
            # Get last 200 characters of output for error message
            output = result.stdout.strip() + result.stderr.strip()
            if len(output) > 200:
                output = output[-200:]
            return (False, f"claude exited {result.returncode}: {output}")
            
    except subprocess.TimeoutExpired:
        return (False, f"claude did not answer in {timeout} s")
    except FileNotFoundError:
        return (False, "claude is not installed")


def choose_planner(env: dict[str, str], probe: callable = claude_available) -> tuple[str, str]:
    """
    Choose the planner based on environment and probe results.
    
    Returns:
        Tuple[str, str]: (planner, reason) where planner is 'claude' or 'local'
        and reason is the reason for the choice.
    """
    if 'AIDEV_TUIOS_PLANNER' in env:
        planner = env['AIDEV_TUIOS_PLANNER']
        if planner in ('claude', 'local'):
            return (planner, 'forced by AIDEV_TUIOS_PLANNER')
    
    # Probe Claude availability
    ok, why = probe()
    if ok:
        return ('claude', '')
    else:
        return ('local', why)


PLANNER_LOCAL = 'local'
PLANNER_CLAUDE = 'claude'


def is_local(planner):
    return planner == PLANNER_LOCAL


GATEWAY_BASE = _cfg('GATEWAY_BASE', 'https://llm.rollet.family/auto')
PLAN_MIN_WINDOW = 49152  # a plan pane needs a window this large (the TrashCan serves 65536)


OWN_MIN_RAM_GB = 32  # a host with this much RAM runs its own 9B at 128K and is measured fast and accurate as a plan pane


def own_server(url='http://127.0.0.1:8080', timeout=2, ram_gb=None, opener=None):
    """
    Describe this host's own llama-server: {'healthy', 'ctx', 'ram_gb'}, or None when it does not answer.
    """
    import urllib.request
    opener = opener or urllib.request.urlopen
    try:
        with opener(url.rstrip('/') + '/props', timeout=timeout) as r:
            ctx = int(json.load(r)['default_generation_settings']['n_ctx'])
    except Exception:
        return None
    if ram_gb is None:
        try:
            ram_gb = int(subprocess.run(['sysctl', '-n', 'hw.memsize'], capture_output=True, text=True,
                                        timeout=5, check=False).stdout.strip()) // 2**30
        except Exception:
            try:
                ram_gb = int(open('/proc/meminfo').readline().split()[1]) // 2**20
            except Exception:
                ram_gb = 0
    return {'healthy': True, 'ctx': ctx, 'ram_gb': ram_gb}


def plan_node(pool):
    """The gateway backend that plans: a healthy backend with the plan role and a window of at least PLAN_MIN_WINDOW,
    the highest rank first; before the gateway reports roles, the Mac mini (macmini-m1) when it is healthy.
    Returns (backend id, model, window) or None. auto-plan lets the gateway pick among plan nodes; a gateway that does
    not report roles yet is addressed by the node-<id> pin."""
    pool = pool or {}
    ok = [(int(b.get('rank') or 0), bid, b) for bid, b in pool.items()
          if b.get('healthy') and 'plan' in (b.get('roles') or []) and int(b.get('window') or 0) >= PLAN_MIN_WINDOW]
    if ok:
        _rank, bid, b = max(ok, key=lambda t: t[0])
        return bid, 'auto-plan', int(b['window'])
    mini = pool.get('macmini-m1') or {}
    if mini.get('healthy') and not mini.get('roles') and int(mini.get('window') or 0) >= PLAN_MIN_WINDOW:
        return 'macmini-m1', 'node-macmini-m1', int(mini['window'])
    return None


def planner_target(pool, key_cmd, mini_url='http://127.0.0.1:8080', mini_model='qwen/qwen3.5-9b', mini_ctx=65536,
                   own=None):
    """
    Pick where the local plan pane runs. pool is the gateway's {backend id: {healthy, window, roles, ...}} (None when
    the gateway cannot be read); key_cmd is the pi apiKey command that reads the gateway key at request time; own is
    own_server() for this host (None when it has no llama-server).

    1. This host's own 9B (plan-local, backend local-9b) when it has at least OWN_MIN_RAM_GB of RAM and a window of at
       least PLAN_MIN_WINDOW. Measured on a 32 GB M2 Pro: 27/30 on the executor scenarios at 112K tokens of context,
       no model swap, nothing leaves the machine.
    2. The gateway's plan node (plan_node: the Mac mini, model auto-plan). The TrashCan never plans: it is a build node.
    3. The Mac mini's own 9B on loopback (plan-local-fallback), for the Mini itself when the gateway cannot be read.
    """
    if own and own.get('healthy') and int(own.get('ram_gb') or 0) >= OWN_MIN_RAM_GB \
            and int(own.get('ctx') or 0) >= PLAN_MIN_WINDOW:
        return {'name': 'plan-local', 'backend': 'local-9b', 'base_url': mini_url, 'model': mini_model,
                'ctx': int(own['ctx']), 'api_key': 'sk-local'}
    node = plan_node(pool)
    if node:
        bid, model, window = node
        return {'name': 'plan-local', 'backend': bid, 'base_url': GATEWAY_BASE, 'model': model, 'ctx': window,
                'api_key': key_cmd}
    ctx = int(own['ctx']) if own and own.get('healthy') and own.get('ctx') else mini_ctx  # the window the server serves
    return {'name': 'plan-local-fallback', 'backend': 'macmini-m1', 'base_url': mini_url, 'model': mini_model,
            'ctx': ctx, 'api_key': 'sk-local'}


def planner_models(base_url: str, model_id: str, ctx: int, api_key: str = 'sk-local') -> dict:
    """
    Return planner model configuration.
    
    Returns:
        Dict: Configuration for the planner provider.
    """
    return {
        'providers': {
            'planner': {
                'baseUrl': base_url.rstrip('/') + '/v1',
                'api': 'openai-completions',
                'apiKey': api_key,
                'models': [{
                    'id': model_id,
                    'reasoning': False,
                    'contextWindow': ctx,
                    'maxTokens': 4096
                }]
            }
        }
    }


def read_events(run_dir: str) -> list[dict]:
    """
    Read events from JSONL files in run_dir.
    
    Returns:
        List[Dict]: List of event dictionaries, or empty list if no events.
    """
    events = []
    
    try:
        for filename in os.listdir(run_dir):
            if filename.endswith('.jsonl'):
                filepath = os.path.join(run_dir, filename)
                try:
                    with open(filepath, 'r') as f:
                        for line in f:
                            line = line.strip()
                            if line:
                                try:
                                    event = json.loads(line)
                                    events.append(event)
                                except json.JSONDecodeError:
                                    # Skip bad lines
                                    continue
                except OSError:
                    # Skip files that can't be read
                    continue
    except OSError:
        # Directory doesn't exist
        pass
    
    return events


def gate_message(events: list[dict], planner: str, has_research: bool, env: dict[str, str]) -> str:
    """
    Generate gate message for local planner.
    
    Returns:
        str: Gate message or empty string if no gate is needed.
    """
    # If not using local planner, no gate
    if planner != 'local':
        return ''
    
    # If no research needed, no gate
    if not has_research:
        return ''
    
    # If gate is explicitly disabled, no gate
    if env.get('AIDEV_TUIOS_PLANNER_GATE') == 'off':
        return ''
    
    # Check if any ask_lumo event with searched=true exists
    for event in events:
        if event.get('kind') == 'ask_lumo' and event.get('searched'):
            return ''
    
    # Check if lumo_waiver event exists
    for event in events:
        if event.get('kind') == 'lumo_waiver':
            return ''
    
    # Need to ask for research
    return 'RESEARCH REQUIRED: Please run ask-lumo about every library, tool or API version the plan touches, or ask-lumo --none-needed "<reason>" when the plan only touches this repository.'


def cache_path(research_dir: str, question: str) -> str:
    """
    Generate cache file path for a question.
    
    Returns:
        str: Path to the cache file.
    """
    # Normalize question: lowercase and collapse whitespace
    normalized = ' '.join(question.lower().split())
    # Get SHA1 hash and take first 12 hex characters
    hash_digest = hashlib.sha1(normalized.encode('utf-8')).hexdigest()
    filename = hash_digest[:12] + '.md'
    return os.path.join(research_dir, filename)


def cache_lookup(research_dir: str, question: str) -> str | None:
    """
    Look up a question in the cache.
    
    Returns:
        Optional[str]: Content of the cached file or None if not found.
    """
    path = cache_path(research_dir, question)
    try:
        with open(path, 'r') as f:
            return f.read()
    except OSError:
        return None


def cache_store(research_dir: str, question: str, reply: str, queries: str) -> str:
    """
    Store a question and reply in the cache.
    
    Returns:
        str: Path to the stored file.
    """
    # Ensure directory exists
    os.makedirs(research_dir, exist_ok=True)
    
    path = cache_path(research_dir, question)
    
    with open(path, 'w') as f:
        f.write(f'QUESTION: {question}\n')
        f.write(f'QUERIES: {queries}\n')
        f.write('\n')
        f.write(reply)
    
    return path