# Personal ai-dev config in _AIDEV_CFG: KEY=VALUE lines from ${AI_DEV_CONFIG:-$HOME/.config/ai-dev}/gateway.env,
# top-level hosts.json entries as host_NAME (no dot). Missing files are silent; consumers keep the old hardcoded value as
# fallback, one lookup per line: ${_AIDEV_CFG[KEY]:-https://example}. Loaded before the 10-* files.
typeset -gA _AIDEV_CFG

() {
	local dir="${AI_DEV_CONFIG:-$HOME/.config/ai-dev}" f line key val
	f="$dir/gateway.env"
	if [[ -r "$f" ]]; then
		while IFS= read -r line; do
			line="${line#"${line%%[![:space:]]*}"}"
			line="${line%"${line##*[![:space:]]}"}"
			[[ -z "$line" || "$line" == \#* ]] && continue
			[[ "$line" != *=* ]] && continue
			key="${line%%=*}"
			val="${line#*=}"
			if [[ "$val" == \"*\" && "$#val" -gt 1 ]]; then
				val="${val#\"}"
				val="${val%\"}"
			elif [[ "$val" == \'*\' && "$#val" -gt 1 ]]; then
				val="${val#\'}"
				val="${val%\'}"
			fi
			_AIDEV_CFG[$key]="$val"
		done <"$f"
	fi
	f="$dir/hosts.json"
	if [[ -r "$f" ]] && command -v jq &>/dev/null; then
		while IFS= read -r line; do
			[[ -z "$line" ]] && continue
			key="${line%%=*}"
			key="host_${key}"
			val="${line#*=}"
			_AIDEV_CFG[$key]="$val"
		done < <(jq -r 'to_entries[] | "\(.key)=\(.value)"' "$f" 2>/dev/null)
	fi
	return 0
}
