#!/usr/bin/with-contenv bashio
# shellcheck shell=bash
# ==============================================================================
# Setup persistent user settings
# ==============================================================================
readonly DIRECTORIES=(app_configs backup homeassistant local_apps media share ssl)
readonly DIRECTORIES_LEGACY_MAP=(addons:local_apps addon_configs:app_configs config:homeassistant)

# Persist fish shell history
if ! bashio::fs.file_exists /data/.fish_history; then
    touch /data/.fish_history
fi
chmod 600 /data/.fish_history

# Persist fish config
if ! bashio::fs.file_exists /data/.fish_config; then
    touch /data/.fish_config
fi
chmod 600 /data/.fish_config

# Persist git config
if ! bashio::fs.file_exists /data/.gitconfig; then
    touch /data/.gitconfig
fi
ln -sf /data/.gitconfig "${HOME}/.gitconfig"

# Persist VS Code server state
if ! bashio::fs.directory_exists /data/.vscode-server; then
    mkdir -p /data/.vscode-server
fi
ln -sf /data/.vscode-server "${HOME}/.vscode-server"

# Make Home Assistant TOKEN available on the CLI
mkdir -p /etc/profile.d
echo "export SUPERVISOR_TOKEN=\"${SUPERVISOR_TOKEN}\"" \
    > /etc/profile.d/homeassistant.sh
{
    echo "ha banner"
    echo "source <(ha completion fish)"
} >> /etc/profile.d/homeassistant.sh

# Links some common directories to the user's home folder
for dir in "${DIRECTORIES[@]}"; do
    ln -sf "/${dir}" "${HOME}/${dir}" \
        || bashio::log.warning "Failed linking common directory: ${dir}"
done

# Legacy paths: keep the old locations working for backwards compatibility.
# Enabled unless explicitly turned off, so existing installs keep working.
if ! bashio::config.false 'legacy_paths'; then
    for link in "${DIRECTORIES_LEGACY_MAP[@]}"; do
        old="${link%%:*}"
        new="${link#*:}"

        ln -sf "/${new}" "/${old}" \
            || bashio::log.warning "Failed linking legacy path: /${old}"
        ln -sf "/${new}" "${HOME}/${old}" \
            || bashio::log.warning "Failed linking legacy path: ${HOME}/${old}"
    done
else
    bashio::log.notice 'Legacy paths have been disabled!'
fi

# Execute init commands
if bashio::config.has_value 'init_commands'; then
    length=$(bashio::config 'init_commands | length')
    for (( i=0; i<length; i++ )); do
        cmd=$(bashio::config "init_commands[${i}]")
        bashio::log.info "Running init command: ${cmd}"
        eval "${cmd}" || bashio::exit.nok "Failed executing init command: ${cmd}"
    done
fi
