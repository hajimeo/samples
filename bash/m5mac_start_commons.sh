#!/usr/bin/env bash
# PURPOSE:
#   List of the common commands used after restarting (or after hibernating) m5mac
#

### Start oMlx OR Mirai OR Apfel if not reachable  #########################
# Currently everytime the Mac sleeps, some services can't be reached until restarted
# If this hostname:8000 and :11435 are not reachable, then restart the services below
_BRIDGE_IP="$(ipconfig getifaddr bridge0)"
_AI_API_KEY="admin123"
if type /opt/homebrew/bin/splash &>/dev/null; then
    if ! curl -sf -m5 -o/dev/null http://${_BRIDGE_IP}:8001/v1/models -H "Authorization: Bearer ${_AI_API_KEY}"; then
        echo "# Restarting splash on $(hostname) because ${_BRIDGE_IP}:8001 is not reachable" >&2; sleep 2
        killall splash
        SPLASH_API_KEY="${_AI_API_KEY}" /opt/homebrew/bin/splash serve --model meta-models/Muse-Glimmer-1.5-30B-GGUF:INT4-Q4_K --kv-format q4_gs32_zpf16 --default-reasoning-effort low --host 0.0.0.0 --port 8001 --allowed-host m5mac --max-memory 26G --idle-release 120m &> /tmp/splash.log &
        sleep 2
        tail -n 20 /tmp/splash.log
    fi
elif type /opt/homebrew/bin/omlx &>/dev/null; then
    if ! curl -sf -m5 -o/dev/null http://${_BRIDGE_IP}:8000/v1/models -H "Authorization: Bearer ${_AI_API_KEY}"; then
        echo "# Restarting omlx on $(hostname) because ${_BRIDGE_IP}:8000 is not reachable" >&2; sleep 2
        /opt/homebrew/bin/brew services restart omlx
    fi
elif type /opt/homebrew/bin/mirai &>/dev/null; then
    # Mirai or oMlx even though the ports are different
    _mirai_model="trymirai/Qwen3.8-27B-S"   # or Qwen3.5-9B-M
    if ! curl -sf -m5 -o/dev/null http://${_BRIDGE_IP}:7990/v1/models; then
        echo "# Starting mirai uzu with '${_mirai_model}' on $(hostname) because ${_BRIDGE_IP}:7990 is not reachable" >&2; sleep 2
        /opt/homebrew/bin/mirai server --model ${_mirai_model} --host 0.0.0.0 --port 7990 &> /tmp/mirai_uzu.log &
        sleep 2
        tail -n 20 /tmp/mirai_uzu.log
    fi
elif type /opt/homebrew/bin/apfel &>/dev/null; then
    if ! curl -sf -m5 -o/dev/null http://${_BRIDGE_IP}:11435/v1/models -H "Authorization: Bearer apfel"; then
        echo "# Restarting apfel on $(hostname) because ${_BRIDGE_IP}:11435 is not reachable" >&2; sleep 2
        /opt/homebrew/bin/brew services restart apfel
        # TODO: Want to use 'fm' but it currently doesn't have --cors option
        #/usr/bin/fm serve --host 0.0.0.0 --port 14345 > /tmp/fm.log 2>&1 &
    fi
fi

# zvac-grep (not using at this moment)
if type /opt/homebrew/bin/zg &>/dev/null; then
    # && /opt/homebrew/bin/zg --server status | grep -q -w 'ready'
    echo "# *Stopping* zvac-grep on $(hostname) ..." >&2; sleep 2
    /opt/homebrew/bin/zg --server off
fi

# No longer using Apple Container
#if ! /opt/homebrew/bin/container system status; then
#    if /opt/homebrew/bin/container system start; then
#        sleep 10
#        /opt/homebrew/bin/kubectl proxy --address='0.0.0.0' --port=16445 --accept-hosts='^.*$' &> /tmp/kubectl_proxy_http_16445.out &
#    fi
#fi
# If Kiac (no longer needed with 'container')
#/opt/homebrew/bin/kiac resume cluster > /tmp/kiac-resume.log 2>&1 && sleep 30
#/opt/homebrew/bin/kubectl proxy --address='0.0.0.0' --port=16443 --accept-hosts='^.*$' > /tmp/kiac-proxy.log 2>&1 &

# If the SSD drive is mounted on the remote mac (m1mac)
if [ -n "${REMOTE_MAC}" ] && ! mount | grep -q '^/dev/disk.+/Volumes/Samsung_T5' && ! mount | grep -q 'nfsmounts/Samsung_T5'; then
    #echo "# Restarting nfsd on ${REMOTE_MAC} and showing exports ..." >&2
    #timeout 30 ssh -t ${REMOTE_MAC} "sudo nfsd restart && sleep 3 && showmount -e"
    echo "# Mounting ~/nfsmounts/Samsung_T5 from ${REMOTE_MAC} ..." >&2
    # Using NFS is because some command line tool such as codex doesn't work with SMB without extra privileges.
    timeout 60 sudo mount -t nfs -o locallocks ${REMOTE_MAC}:/Volumes/Samsung_T5 $HOME/nfsmounts/Samsung_T5
    if [ $? -ne 0 ]; then
        echo "# Failed to mount ~/nfsmounts/Samsung_T5 from ${REMOTE_MAC}" >&2
        echo " Use: ssh -t ${REMOTE_MAC} \"sudo nfsd restart && sleep 3 && showmount -e\""; sleep 3
        # When /etc/exports is modified, sudo nfsd checkexports
    fi
fi
