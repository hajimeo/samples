# source /dev/stdin <<< "(curl https://raw.githubusercontent.com/hajimeo/samples/master/runcom/bash_aliases.sh --compressed)"

## Simple/generic alias commands (some need pip though) ################################################################
# 'cd' to last modified directory
alias cdl='cd "`ls -dtr ./*/ | tail -n 1`"'
function cd_nfs() {
    local _dir="${1:-"."}"
    local _nfs_path="${2:-"$HOME/Documents/cases_nfs"}"
    local _abs_path="$(readlink -f "${_dir%/}")"
    # Replace /cases/ or /cases_xxxx/ to /cases_nfs/
    if [[ ! "${_abs_path}" =~ \/cases[^/]*\/(.+) ]]; then
        echo "Error: ${_abs_path} is not under /cases/ or /cases_xxxx/" >&2
        return 1
    fi
    local _cd_path="${_nfs_path%/}/${BASH_REMATCH[1]}"
    cd "${_cd_path}" || return $?
}
alias fdn='find . -name' # Changed from 'fd` as it may conflict with actual fd command
alias fdp='find . -path'
alias sha1R='find . -type f -exec sha1sum "{}" \;'
alias fcv='fc -e vim'
alias vim0='vim -u NONE -N -c "syn off" -c "set nowrap"' # handy when you process large text
if ! type mvim &>/dev/null && [ -x "/Applications/MacVim.app/Contents/bin/mvim" ]; then
    alias mvim='/Applications/MacVim.app/Contents/bin/mvim'
    #alias mvim='open -na "MacVim"'
fi
if ! type mvimdiff &>/dev/null && [ -x "/Applications/MacVim.app/Contents/bin/mvimdiff" ]; then
    alias mvimdiff='/Applications/MacVim.app/Contents/bin/mvimdiff'
fi
# like dos2unix
alias crlf2lf='vim -c "set ff=unix" -c ":x"'
# 'time' with format
alias timef='/usr/bin/time -f"[%Us user %Ss sys %es real %MkB mem]"' # brew install gnu-time --with-default-names
# In case 'tree' is not installed
if type tree &>/dev/null; then
    function tree() {
        readlink -f "${1%/}"
        find "${1%/}" | sort | sed '1d;s/^\.//;s/\/\([^/]*\)$/|-- \1/;s/\/[^/|]*/|  /g'
    }
fi
# Debug network performance with curl
alias curld='curl -w "\ntime_namelookup:\t%{time_namelookup}\ntime_connect:\t%{time_connect}\ntime_appconnect:\t%{time_appconnect}\ntime_pretransfer:\t%{time_pretransfer}\ntime_redirect:\t%{time_redirect}\ntime_starttransfer:\t%{time_starttransfer}\n----\ntime_total:\t%{time_total}\nhttp_code:\t%{http_code}\nsize_download:\t%{size_download}\nspeed_download:\t%{speed_download}\nspeed_upload:\t%{speed_upload}\n"'
# output the longest line *number* as wc|gwc -L does not show the line number
alias line_lengths='awk "{ print $0, length }"'
alias longest_line_no="awk 'length > max_length { max_length = length; longest_line_num = NR } END { print longest_line_num }'"
# count a specific character from each line with the line number. eg. gunzip -c large.sql.gz |
function count_char() {
    awk '/'$1'/ {print NR, gsub(/'$1'/, "", $0)}' $2 # if '/' needs to be '\/'
    # then `sed -n '<line_num>p' ./file.txt
}
# Sum integer in a column by using paste (which concatenates files or characters(+))
#alias sum_cols="gpaste -sd+ | bc"
alias sum_cols="paste -sd+ - | bc"
alias sum_and_count="awk '{ c+=1;s+=\$1 }; END { print \"sum:\"s\", count:\"c\"\" }'"
# diff side-by-side ignoring whitespace diff
alias diffY="diff -wy --suppress-common-lines"
type mdfind &>/dev/null && alias mdfindN="mdfind kMDItemFSName="
type mdfind &>/dev/null && alias mdfindSize="mdfind 'kMDItemFSSize > 209715200 && kMDItemContentModificationDate < \$time.now(-2419200)' | while read -r _l;do ls -lh \"\${_l}\"; done | sort -k5 -h | tail -n20"
alias noalnum='tr -cd "[:alnum:]._-"'
alias gzipk='gzip -k'
# Configure .ssh/config. Not using -f and autossh
#alias s5proxy='netstat -tln | grep -E ":38081\s+" || ssh -4gC2TxnN -D38081'
#sudo mdutil -d /Volumes/Samsung_T5
# not using sudo which may generate error if /var/db/locate.database is not accessible
[ -s /usr/libexec/locate.updatedb ] && alias updatedb='sudo FILESYSTEMS="hfs ufs apfs exfat" /usr/libexec/locate.updatedb'

#type zsh &>/dev/null && alias zzhi='env /usr/bin/arch -x86_64 /bin/zsh —-login'
type zsh &>/dev/null && alias ibrew="arch -x86_64 /usr/local/bin/brew"
type zsh &>/dev/null && alias pbrew="ALL_PROXY=http://proxyuser:proxypwd@dh1:28081 arch -x86_64 /usr/local/bin/brew"


## Common software/command but need to install #######################################################################
alias qcsv='q -O -d"," -T --disable-double-double-quoting'
alias qtsv="q -O -T -d$'\t'"
alias pgbg='pgbadger --timezone 0'
alias tabby_start='TABBY_DISABLE_USAGE_COLLECTION=1 tabby serve --device metal --model TabbyML/StarCoder-1B &>/tmp/tabby.out &'
alias caddy_reverse='caddy reverse-proxy --debug --change-host-header --header-up "REMOTE_USER: admin" --to '
# to switch/check out to specific tag, `rm3Vers "release-3.90.2-06"` first
alias codeNexus='codium -r . $HOME/IdeaProjects/nexus-internal'
alias codeIQ='codium -r . $HOME/IdeaProjects/insight-brain'
alias resp='codium -r RESPONSE.md'
#alias quickmd='open -a QuickMD'

alias opencode-cli='/Applications/OpenCode.app/Contents/MacOS/opencode-cli'
alias opencode='/Applications/OpenCode.app/Contents/MacOS/OpenCode'
alias chatgpt='open -a ChatGPT'
alias gpt='open -a ChatGPT .'
function pdf2md() {
    local _pdf="${1}"
    local _md="${2}"
    local _force="${3:-"${PDF2MD_FORCE:-""}"}"
    local _keep_image="${4:-"${PDF2MD_KEEP_IMAGE:-"off"}"}"    # "on" or "off"
    # if _pdf is empty, search all pdf files in current directory and convert to md
    if [ -d "${_pdf}" ]; then
        # not using iname as only .pdf is supported currently
        find "${_pdf%/}" -type f -name "*.pdf" | while read -r f; do
            pdf2md "$f" "${_md}" "${_force}" "${_keep_image}" || echo "Failed to convert ${f}" >&2
        done
        return $?
    fi

    if [ -z "${_md}" ]; then
        _md="${_pdf%.pdf}.md"
    fi

    #pdftotext -layout "${_pdf}" - | pandoc -f plain -t markdown -o "${_md}"
    if [ -s "${_md}" ] && [ -z "${_force}" ]; then
        echo "File ${_md} already exists, skipping ${_pdf}" >&2
        return 0
    fi
    # brew is 1.5.1 as of today, so npm install -g @llamaindex/liteparse
    lit parse "${_pdf}" --format markdown --image-mode "${_keep_image:-"off"}" --no-ocr -o "${_md}"
    echo "Converted ${_pdf} to ${_md}" >&2
}

## Git #################################################################################################################
# Show current tag
alias git_tag_crt='git describe --tags'
alias git_crt_tag=git_tag_crt
alias git_tag_hash='git tag --contains'
alias git_switch='git switch --detach'
# To list release-<version>
function git_tags() {
    local _project="${1:-"."}" # eg: $HOME/IdeaProjects/samples
    local _checkout_to="$2"
    local _checkout_opts="$3"
    if [ -n "${_checkout_to}" ]; then
        git -C "${_project%/}" checkout ${_checkout_opts} "${_checkout_to}"
        return $?
    fi
    git -C "${_project%/}" tag -l | sort --version-sort # | grep -oE "\d+\.\d+\.\d+\-\d+"
    if type git_switch &>/dev/null; then
        echo "# To switch to a specific tag: git_switch <tag_name> (or git_tags <tag_name>)" >&2
    fi
}
# compare commits: git diff <commit1>[..<commit2>]
# compare tags
function git_comp_tags() {
    local _tag1="$1"
    local _tag2="$2"
    local _diff="$3"
    local _fetched="$(find . -maxdepth 3 -type f -name "FETCH_HEAD" -mmin -60 -print 2>/dev/null)"
    if [ -z "${_fetched}" ]; then
        git fetch
    fi
    if [ -z "${_tag2}" ]; then
        git tag --list ${_tag1} | tail
    else
        if [[ "${_diff}" =~ ^[yY] ]]; then
            git diff ${_tag1} ${_tag2}
        else
            git log ${_tag1} ${_tag2}
        fi
    fi
}
# find branches or tags which contains a commit
function git_search() {
    local _search="$1"
    local _git_repo="${2:-"."}"
    for c in $(git -C "${_git_repo}" log --all --grep "$_search" | grep ^commit | cut -d ' ' -f 2); do git branch -r --contains $c; done
    for c in $(git -C "${_git_repo}" log --all --grep "$_search" | grep ^commit | cut -d ' ' -f 2); do git tag --contains $c; done
}


## Python ##############################################################################################################
#pip tends to cause a lot of issue and using -m is safer
alias pip='python3 -m pip'
#virtualenv -p python3 $HOME/.pyvenv
function pyvTest() {
    local _dir="${1:-".venv"}"
    if [ ! -d "${_dir%/}" ]; then
        python3 -m venv "${_dir%/}" || return $?
        echo "Created virtual environment in ${_dir%/}" >&2
    else
        echo "Using existing virtual environment in ${_dir%/}" >&2
        echo "May want to execute 'python3 -m venv --upgrade ${_dir%/}'" >&2
    fi
    source ${_dir%/}/bin/activate
}
#alias pyv='pyenv activate mypyvenv'    # I felt pyenv is slow, so not using
alias pyv='source $HOME/.pyvenv/bin/activate'
alias pyvN='source $HOME/.pyvenv_new/bin/activate'

alias urlencode='python3 -c "import sys;from urllib import parse; print(parse.quote(sys.argv[1] if len(sys.argv) > 1 else sys.stdin.read().strip()))"'
alias urldecode='python3 -c "import sys;from urllib import parse; print(parse.unquote(sys.argv[1] if len(sys.argv) > 1 else sys.stdin.read().strip()))"'
# base64 encode/decode (alternatives are coreutils's base64 or openssl base64 -e|-d)
alias b64encode='python3 -c "import sys, base64; print(base64.b64encode((sys.argv[1] if len(sys.argv) > 1 else sys.stdin.read().strip()).encode(\"utf-8\")).decode())"'
#alias b64encode='python -c "import sys, base64; print(base64.b64encode(sys.argv[1]))"'
alias b64decode='python3 -c "import sys,base64,urllib.parse; b=(sys.argv[1] if len(sys.argv) > 1 else sys.stdin.read().strip()); b=urllib.parse.unquote(b); b += \"=\" * ((4-len(b)%4)%4);print(base64.b64decode(b).decode())"' # .decode() to remove "b'xxxx"

alias htmlencode="python3 -c \"import sys,html;print(html.escape(sys.argv[1] if len(sys.argv) > 1 else sys.stdin.read().strip()))\""
alias htmldecode="python3 -c \"import sys,html;print(html.unescape(sys.argv[1] if len(sys.argv) > 1 else sys.stdin.read().strip()))\""
alias utc2int='python3 -c "import sys,time,dateutil.parser;from datetime import timezone;print(int(dateutil.parser.parse(sys.argv[1]).replace(tzinfo=timezone.utc).timestamp()))"' # doesn't work with yy/mm/dd (2 digits year)
alias int2utc='python3 -c "import sys,datetime;print(datetime.datetime.fromtimestamp(int(sys.argv[1][0:10]), tz=datetime.timezone.utc).isoformat())"'
alias dec2hex='printf "%x\n"'
alias hex2dec='printf "%d\n"'
#alias python_i_with_pandas='python3 -i <(echo "import sys,json;import pandas as pd;f=open(sys.argv[1]);jd=json.load(f);df=pd.DataFrame(jd);")'   # Start python interactive after loading json object in 'df' (pandas dataframe)
alias python_i_with_pd_json='python3 -i <(echo "import sys,json;import pandas as pd;df=pd.read_json(sys.argv[1]);print(df)")' # to convert list/dict pdf.values.tolist()
alias python_i_with_pd_csv='python3 -i <(echo "import sys;import pandas as pd;df=pd.read_csv(sys.argv[1],escapechar=\"\\\\\", index_col=False);print(df)")'
alias python_i_with_json='python3 -i <(echo "import sys,json;js=json.load(open(sys.argv[1]));print(\"js\");")'
alias json2csv='python3 -c "import sys,json;import pandas as pd;pdf=pd.read_json(sys.argv[1]);pdf.to_csv(sys.argv[1]+\".csv\", header=True, index=False)"'
# Read xml file, then convert to dict, then print json
alias xml2json='python3 -c "import sys,xmltodict,json;print(json.dumps(xmltodict.parse(open(sys.argv[1]).read()), indent=4, sort_keys=True))"'
# simplest json pretty print
alias pjt='sed "s/,$//" | while read -r _l || [ -n "$_l" ];do echo "${_l}" | python3 -m json.tool; done'
# this one is from a *JSON* file
#alias prettyjson='python3 -c "import sys,json;print(json.dumps(json.load(open(sys.argv[1])), indent=4, sort_keys=True))"'
# echo "json like string" | prettyjson
alias prettyjson='python3 -c "import sys,json;print(json.dumps(json.loads(sys.stdin.read()), indent=4, sort_keys=True))"'
# Pretty|Tidy print XML. NOTE: without encoding, etree.tostring returns bytes, which does not work with print()
#alias prettyxml='python3 -c "import sys;from lxml import etree;t=etree.parse(sys.argv[1].encode(\"utf-8\"));print(etree.tostring(t,encoding=\"unicode\",pretty_print=True))"'
#alias prettyxml='xmllint --format'
# echo "xml like string" | prettyxml
alias prettyxml='python3 -c "import sys;from lxml import etree;t=etree.fromstring(sys.argv[1] if len(sys.argv) > 1 else sys.stdin.read().strip());print(etree.tostring(t,encoding=\"unicode\",pretty_print=True))"'
# TODO: find with sys.argv[2] (no ".//"), then output as string
alias xml_get='python3 -c "import sys;from lxml import etree;t=etree.parse(sys.argv[1]);r=t.getroot();print(r.find(sys.argv[2],namespaces=r.nsmap))"'
# Search with 2nd arg and output the path(s)
alias xml_path='python3 -c "import sys,pprint;from lxml import etree;t=etree.parse(sys.argv[1]);r=t.getroot();pprint.pprint([t.getelementpath(x) for x in r.findall(\".//\"+sys.argv[2],namespaces=r.nsmap)])"'
# Strip XML / HTML to get text. NOTE: using sys.stdin.read. (TODO: maybe </br> without new line should add new line)
alias strip_tags='python3 -c "import sys,html,re;rx=re.compile(r\"<[^>]+>\");print(html.unescape(rx.sub(\"\",sys.argv[1] if len(sys.argv) > 1 else sys.stdin.read().strip())))"'
alias escape4json='python3 -c "import sys,json;print(json.dumps(sys.argv[1] if len(sys.argv) > 1 else sys.stdin.read().strip()))"'
alias jp='pyv && jupyter-lab --AiExtension.allowed_providers=ollama &> /tmp/jupyter-lab.out' # not using & as I tend to forget to stop
alias jn='pyv && jupyter-notebook &> /tmp/jupyter-notebook.out'
# php -S 0.0.0.0:7999
alias startWeb='python3 -m http.server' # specify port (default:8000) if python2: python -m SimpleHTTPServer 8000


## Java / jar related ####################################################################################
# https://www.metabase.com/start/oss/jar
alias kill_all_sonatype='jps | grep -E "(sonatype-nexus-repository|insight-brain-service)" | cut -d" " -f1 | xargs -t kill'
alias mb='${JAVA_HOME_21%/}/bin/java --add-opens java.base/java.nio=ALL-UNNAMED -jar $HOME/Apps/metabase.jar' # port is 3000
alias vnc='java -Xmx2g -jar $HOME/Apps/tightvnc-jviewer.jar &>/tmp/vnc-java-viewer.out &'
#alias vnc='java -jar $HOME/Applications/VncViewer-1.9.0.jar &>/tmp/vnc-java-viewer.out &'
alias samurai='java -Xmx4g -jar $HOME/Apps/samurali/samurai.jar &>/tmp/samurai.out &'
alias tda='java -Xmx4g -jar $HOME/Apps/tda-bin-2.4/tda.jar &>/tmp/tda.out &' #https://github.com/irockel/tda/releases/latest
alias gcviewer='java -Xmx4g -jar $HOME/Apps/gcviewer-1.37-SNAPSHOT.jar'      # &>/tmp/gcviewer.out & # Mac can't stop this so not put in background
alias gitbucket='java -jar gitbucket.war &> /tmp/gitbucket.out &'            #https://github.com/gitbucket/gitbucket/releases/download/4.34.0/gitbucket.war
#alias groovyi='groovysh -e ":set interpreterMode true"'
alias groovyi='JAVA_HOME="$JAVA_HOME_25" groovysh'
alias jenkins='${JAVA_HOME_17%/}/bin/java -Djava.util.logging.config.file=$HOME/Apps/jenkins-logging.properties -jar $HOME/Apps/jenkins.war' #curl -o $HOME/Apps/jenkins.war -L https://get.jenkins.io/war-stable/2.426.3/jenkins.war
# http (but https fails) + reverse proxy server https://www.mock-server.com/mock_server/getting_started.html
alias mockserver='java -jar $HOME/Apps/mockserver-netty.jar'                                      #curl -o $HOME/Apps/mockserver-netty.jar -L https://search.maven.org/remotecontent?filepath=org/mock-server/mockserver-netty/5.11.1/mockserver-netty-5.11.1-jar-with-dependencies.jar
alias jkCli='java -jar $HOME/Apps/jenkins-cli.jar -s http://localhost:8080/ -auth admin:admin123' #curl -o $HOME/Apps/jenkins-cli.jar -L http://localhost:8080/jnlpJars/jenkins-cli.jar
[ -f $HOME/IdeaProjects/samples/misc/orient-console.jar ] && alias orient-console="${JAVA_HOME_8:-"/Library/Java/JavaVirtualMachines/zulu-8.jdk/Contents/Home"}/bin/java -jar $HOME/IdeaProjects/samples/misc/orient-console.jar"
[ -f $HOME/IdeaProjects/samples/misc/pg-console.jar ] && alias pg-console="java -jar $HOME/IdeaProjects/samples/misc/pg-console.jar"
function h2-console() {
    local _ver="${1}"
    if [ -s "./h2-console.jar" ]; then
        local _real_jar="$(readlink -f "./h2-console.jar")"
        echo "Warning: ./h2-console.jar (${_real_jar}) exits. Not swapping" >&2
        sleep 2
    else
        local _jars_dir="$HOME/IdeaProjects/samples/misc"
        local _sfx=""
        if [[ "${_ver}" =~ 196$ ]]; then
            _sfx=""
        elif [[ "${_ver}" =~ 200$ ]]; then
            _sfx="_v200"
        elif [[ "${_ver}" =~ 224$ ]]; then
            _sfx="_v224"
        elif [[ "${_ver}" =~ 232$ ]]; then
            _sfx="_v232"
        elif [[ "${_ver}" =~ 240$ ]]; then
            _sfx="_v240"
        elif [[ "${_ver}" =~ nexus.mv.db ]]; then
            _sfx="_v240"
            _ver=""
        else
            _ver=""
        fi
        if [ -s "${_jars_dir}/h2-console${_sfx}.jar" ]; then
            _jar="${_jars_dir}/h2-console${_sfx}.jar"
        else
            echo "Error: ${_jars_dir}/h2-console${_sfx}.jar not found" >&2
            return 1
        fi
        ln -svf "${_jar}" "./h2-console.jar"
    fi
    # If _ver is set, pass the arguments from 2nd arg to java command, otherwise just pass all.
    local _ge=1
    if [ -n "${_ver}" ]; then
        shift
        _ge=0
    fi
    if [ "$#" -ge ${_ge} ]; then
        ${JAVA_HOME:-${JAVA_HOME_17}}/bin/java -jar ./h2-console.jar "$@"
    fi
}
#[ -f $HOME/IdeaProjects/samples/misc/blobpath.jar ] && alias blobpathJ="java -jar $HOME/IdeaProjects/samples/misc/blobpath.jar"
# JAVA_HOME_11 is set in bash_profile.sh
alias matJ11='/Applications/mat.app/Contents/MacOS/MemoryAnalyzer -vm ${JAVA_HOME_11%/}/bin'
if [ -s $HOME/IdeaProjects/samples/bash/patch_java_v2.sh ]; then
    alias patchJava='$HOME/IdeaProjects/samples/bash/patch_java_v2.sh'
fi


### Docker/K8s/VM related ########################################################################################
#alias rdocker="DOCKER_HOST='tcp://dh1:2375' docker"
alias rdocker="ssh dh1 docker"
alias docker_rmi_old="docker images | grep '(years|[0-9][0-9]+ months) ago' | awk '{print \$3}' | uniq | xargs -I{} docker rmi {}"
alias docker_rm_old="docker ps -a | grep -E '(years|[0-9][0-9]+ months) ago\s+Exited' | awk '{print \$1}' | xargs -P2 -I{} docker rm {}"
# virt-manager remembers the connections, so normally would not need to start in this way.
alias kvm='virt-manager -c "qemu+ssh://virtuser@dh1/system?socket=/var/run/libvirt/libvirt-sock" &>/tmp/virt-manager.out &'
# skopeoCp nxrm3helmha-k8s.standalone.localdomain/docker-quay-proxy/buildah/stable:v1.21.4 "nxrm3helmha-k8s.standalone.localdomain/docker-quay-proxy/buildah/stable:v1.21.4_amd64" "amd64"
function utmVmIP() {
    local _vm_name="${1-"Ubuntu 22.04"}"
    local _ip_regex="${2:-"^192"}"
    if [ ! -x "/Applications/UTM.app/Contents/MacOS/utmctl" ]; then
        echo "Error: /Applications/UTM.app/Contents/MacOS/utmctl not found" >&2
        return 1
    fi
    # If no _vm_name is provided, list all VMs and their IPs
    if [ -z "${_vm_name}" ]; then
        /Applications/UTM.app/Contents/MacOS/utmctl list | rg '\s+started\s+(.+)' -o -r '$1' | while read -r _vm; do
            local _ip="$(/Applications/UTM.app/Contents/MacOS/utmctl ip-address "${_vm}" | grep -E "${_ip_regex}" | awk '{print $1}')"
            echo "${_vm}: ${_ip}"
        done
        return 0
    fi
    /Applications/UTM.app/Contents/MacOS/utmctl ip-address "${_vm_name}" | grep -E "${_ip_regex}" | awk '{print $1}'
}

function skopeoCp() {
    local _src="${1}"   # nxrm3helmha-k8s.standalone.localdomain/docker-proxy/buildah/stable:v1.21.4
    local _dst="${2}"   # {image_name_without_slash}_{tag}.tar:{image_name_without_slash}:{tag}
    local _arch="${3}"
    local _os="${4-"linux"}"
    if [ -z "${_dst}" ]; then
        [[ "${_src}" =~ /([^:]+)(:[^:/]+)?$ ]] || return 1
        local image_name_without_slash="${BASH_REMATCH[1]}"
        # Remove "/" from image_name_without_slash
        image_name_without_slash="${image_name_without_slash//\//_}"
        local tag_with_colon="${BASH_REMATCH[2]:-":latest"}"
        _dst="docker-archive:${image_name_without_slash}_${tag_with_colon#*:}.tar:${image_name_without_slash}:${tag_with_colon#*:}"
    elif [[ ! "${_dst}" =~ ^docker: ]]; then
        _dst="docker://${_dst}"
    fi
    local _cmd_args=" docker://${_src} ${_dst}"
    if [ -n "${_arch}" ]; then
        _cmd_args="--override-arch=${_arch} ${_cmd_args}"
    fi
    if [ -n "${_os}" ]; then
        _cmd_args="--override-os=${_os} ${_cmd_args}"
    fi
    if [ -z "${_arch}" ] && [ -z "${_os}" ]; then
        _cmd_args="--all ${_cmd_args}"
    fi
    echo "skopeo --debug copy ${_cmd_args}" >&2; sleep 1
    eval "skopeo --debug copy ${_cmd_args}"
}
#dhTags "alpine" "library"
function dhTags() { # docker list tags
    local _image="${1}"
    local _namespace="${2}"
    local _size="${3:-"10"}"
    if [ -n "${_namespace}" ]; then
        _image="namespaces/${_namespace%/}/repositories/${_image%/}"
    else
        _image="repositories/${_image%/}"
    fi
    curl -L -sSf "https://registry.hub.docker.com/v2/${_image%/}/tags?page_size=${_size}" | pjt
}
alias podmand="podman --log-level debug" && alias podman_login="podman --log-level debug login --tls-verify=false" && alias podman_pull="podman --log-level debug pull --tls-verify=false" && alias podman_push="podman --log-level debug push --tls-verify=false"
alias podman_delete_all='podman system prune --all' # --force && podman rmi --all
#type microk8s &>/dev/null && alias kubectl="microk8s kubectl"
alias kPods='kubectl get pods --show-labels -A'
alias radarM5mac='KUBECONFIG="$HOME/.kube/config_m5mac" radar'
function kShell() {
    local _pod="${1}"
    local _ns="${2}"
    #kubectl get pods -n sonatype-ha -l name=nxiqha-iq-server -o jsonpath={.items[0].metadata.name} | head -n1
    if [[ "${_pod}" =~ ^(iq|iqha|IQHA) ]]; then
        _pod="$(kPods | grep -m1 'name=nxiqha-iq-server,pod-template-hash=' | awk '{print $2}')"
    elif [[ "${_pod}" =~ ^(rmha|RMHA) ]]; then
        _pod="$(kPods | grep -m1 'app.kubernetes.io/name=nxrm-ha' | awk '{print $2}')"
    elif [[ "${_pod}" =~ ^(rm|RM) ]]; then
        _pod="$(kPods | grep -m1 'app.kubernetes.io/name=nxrm' | awk '{print $2}')"
    fi
    if [ -z "${_ns}" ]; then
        _ns="$(kubectl get pods -A | grep -E "\s${_pod}\s.+\sRunning\s" | awk '{print $1}')"
        [ -z "${_ns}" ] && return 1
    fi
    # 3.91 doesn't have bash
    kubectl exec "${_pod}" -n "${_ns}" -t -i -- sh
}
function kConfMerge() {
    local _append="${1}"
    local _orig="${2:-"$HOME/.kube/config"}"
    local _merged="${3:-"./merged_kube_config"}"
    [ -s "${_append}" ] || return 1
    KUBECONFIG=${_orig}:${_append} kubectl config view --flatten >${_merged} || return $?
    echo "Created ${_merged}"
}
if [ -s "$HOME/.kube/support_test_config" ]; then
    alias awsSpt='aws-vault exec support -- aws'
    alias kcSpt='aws-vault exec support -- kubectl'
fi


## Non default (usually my developed scripts) alias commands ############################
# Load/source my own searching utility functions / scripts
#mkdir -p $HOME/IdeaProjects/samples/bash; curl -o $HOME/IdeaProjects/samples/bash/log_search.sh https://raw.githubusercontent.com/hajimeo/samples/master/bash/log_search.sh
if [ -d $HOME/IdeaProjects/samples/bash ]; then
    alias logT="pyvN; source $HOME/IdeaProjects/samples/bash/log_tests.sh"
    alias logTest="pyvN;$HOME/IdeaProjects/samples/bash/log_tests.sh"
    alias setupRm3="source $HOME/IdeaProjects/samples/bash/setup_nexus3_repos.sh"
    alias setupNexus3="source $HOME/IdeaProjects/samples/bash/setup_nexus3_repos.sh"
    alias setupIq="source $HOME/IdeaProjects/samples/bash/setup_nexus_iq.sh"
    alias ss="bash $HOME/IdeaProjects/samples/bash/setup_standalone.sh"
fi
if [ -d $HOME/IdeaProjects/work/bash ]; then
    alias srcLog="pyvN; source $HOME/IdeaProjects/work/bash/log_search.sh"
    alias srcRm="logT; source $HOME/IdeaProjects/work/bash/log_tests_nxrm.sh"
    alias srcIq="logT; source $HOME/IdeaProjects/work/bash/log_tests_nxiq.sh"
    alias logRm="pyvN;$HOME/IdeaProjects/work/bash/log_tests_nxrm.sh && srcRm"
    alias logIq="pyvN;$HOME/IdeaProjects/work/bash/log_tests_nxiq.sh && srcIq"
    alias instSona="source $HOME/IdeaProjects/work/bash/install_sonatype.sh"
fi
#alias xmldiff="python3 $HOME/IdeaProjects/samples/python/xml_parser.py" # this is for Hadoop xml files

if type echolines &>/dev/null; then
    alias line_duration='ELAPSED_REGEX="^\d\d\d\d-\d\d-\d\d.(\d\d:\d\d:\d\d.\d\d\d)" ASCII_DISABLED=Y echolines "" "^\d\d\d\d-\d\d-\d\d.\d\d:\d\d:\d\d.\d\d\d" "^\d\d\d\d-\d\d-\d\d.\d\d:\d\d:\d\d.\d\d\d" | rg "^#\s*([^\|]+)\|\s*([^\|]+)\|\s*([^\|]+)" -o -r "\"\$1\",\"\$2\",\$3"'
fi


## Chrome aliases for Mac (URL needs to be IP as hostname wouldn't be resolvable on remote) ###########################
#alias shib-local='open -na "Google Chrome" --args --user-data-dir=$HOME/.chromep/local --proxy-server=socks5://localhost:28081'
#alias shib-dh1='open -na "Google Chrome" --args --user-data-dir=$HOME/.chromep/dh1 --proxy-server=socks5://dh1:28081 http://192.168.1.31:4200/webuser/'
alias chrome-def='open -na "Google Chrome" --args --user-data-dir="$HOME/Library/Application Support/Google/Chrome" --profile-directory="Default"'
alias chrome-work='open -na "Google Chrome" --args --user-data-dir=$HOME/.chromep/work'
alias chrome-dh1='open -na "Google Chrome" --args --user-data-dir=$HOME/.chromep/dh1 --proxy-server=http://dh1:28080'
alias k8s-dh1='open -na "Google Chrome" --args --user-data-dir=$HOME/.chromep/k8s-dh1 --proxy-server=socks5://dh1:38081'
alias hblog='open -na "Google Chrome" --args --user-data-dir=$HOME/.chromep/hajigle https://www.blogger.com/blogger.g?blogID=9018688091574554712&pli=1#allposts'
#alias geminiWeb='open -na "Google Chrome" --args --app="https://gemini.google.com/u/1/app"'
alias geminiWeb='open -na "Google Chrome" --args --user-data-dir=$HOME/.chromep/work --app="https://gemini.google.com/"'
alias kapaWeb='open -na "Google Chrome" --args --user-data-dir=$HOME/.chromep/work --app="https://chat.kapa.ai/dadecd3d-2984-46d3-9c6b-09df9a67668c"'
# pretending windows chrome on Linux
#alias winchrome='/opt/google/chrome/chrome --user-data-dir=$HOME/.chromep --proxy-server=socks5://localhost:38081  --user-agent="Mozilla/5.0 (Windows NT 10.0; WOW64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/88.0.4324.96 Safari/537.36"'

alias vncm5mac="open vnc://m5mac"


## Work specific aliases ############################################################################################3
# Slack API Search
[ -s $HOME/IdeaProjects/samples/python/SimpleWebServer.py ] && alias slackS="pyvN && cd $HOME/IdeaProjects/samples/python/ && python3 ./SimpleWebServer.py &> /tmp/SimpleWebServer.out &"
# up to python 3.11
alias smtpdemo='python3 -m smtpd -n -c DebuggingServer localhost:2500'
if [ -s "${HOME%/}/.mcps.json" ]; then
    #go install github.com/mark3labs/mcphost@latest    # NOTE: this is deprecated and replaced by Kit
    alias mcp-cli='mcphost -m ollama:gemma4:12b-it-qat --config '${HOME%/}/.mcps.json
    #go install github.com/mark3labs/kit/cmd/kit@latest
    alias kit-cli='kit -m ollama/gemma4:12b-it-qat --max-tokens 524288 --config '${HOME%/}/.mcps.json
fi
if [ -s "$HOME/IdeaProjects/samples/python/support-app/support_app.py" ]; then
    alias spt-app="source $HOME/.venv_support/bin/activate && streamlit run $HOME/IdeaProjects/samples/python/support-app/support_app.py --client.toolbarMode=\"viewer\""
    alias spt-app-prewarm="source $HOME/.venv_support/bin/activate && python $HOME/IdeaProjects/samples/python/support-app/support_app.py --prewarm"
    alias spt-app-client="source $HOME/.venv_support/bin/activate && streamlit run $HOME/IdeaProjects/samples/python/support-app/support_app.py"
fi


### Functions (some command syntax does not work with alias eg: sudo) ##################################################
# mac doesn't have namei (util-linux)
#_d="$(readlink -f "${_path}")"
#while true; do ls -ld ${_d}; _d="$(dirname "${_d}")" || break ; [ "${_d}" = "/" ] && break; done
function namei_l() {
    local _path="$1"
    local _full_path="$(readlink -f "${_path}")"
    while true; do
        if [ -f "${_full_path}" ]; then
            echo "$(ls -l ${_full_path})"
        elif [ -d "${_full_path}" ]; then
            echo "$(ls -ld ${_full_path})"
        else
            echo "${_path} - No such file or directory"
        fi
        [ "${_path}" == "/" ] && break
        _path="$(dirname "${_path}")"
    done
}
function iconv_utf8() {
    # To cleanup/remove accent characters for UTF-8
    local _file="${1}"
    local _in_encoding="${2:-"ISO-8859-1"}"
    [ ! -s "${_file}" ] && return 1
    local _result="$(iconv -f ${_in_encoding} -t UTF-8 ${_file})" || return $?
    echo "${_result}" >"${_file}"
}
function fcat() {
    local _name="$1"
    local _find_all="$2"
    local _max_depth="${3:-"7"}"
    local _result=1
    # Accept not only file name but also /<dir>/<filename> so that using grep
    for _f in $(find . -maxdepth ${_max_depth} -type f -print | grep -w "${_name}$"); do
        echo "# ${_f}" >&2
        cat "${_f}" && _result=0
        [[ "${_find_all}" =~ ^(y|Y) ]] || break
        echo ''
    done
    return ${_result}
}

function Vim() {
    local _file_path="$1"
    # If file is larger than 512MB, starts with vim0, otherwise vim.
    if [ -s "${_file_path}" ] && [ $(stat -f %z "${_file_path}") -gt 536870912 ]; then
        vim0 "${_file_path}"
    else
        vim "${_file_path}"
    fi
}

function fvim() {
    local _name="$1"
    local _find_all="$2"
    local _max_depth="${3:-"7"}"
    local _result=1
    # Accept not only file name but also /<dir>/<filename> so that using grep
    for _f in $(find . -maxdepth ${_max_depth} -type f -print | grep "/${_name}$"); do
        echo "# ${_f}" >&2
        vim "${_f}" && _result=$?
        [[ "${_find_all}" =~ ^(y|Y) ]] || break
        echo ''
    done
    return ${_result}
}

function lns() {
    if [ -L "$2" ]; then rm -i "$2" || return $?; fi
    if [ -d "$2" ]; then rmdir "$2" || return $?; fi
    ln -v -s "$(realpath "$1")" "$2"
}


function unzips() {
    local __doc__="unzip file(s) with ditto if available"
    # TODO: Should this use "ditto -xk {zip} ."?
    for _f in "$@"; do
        local _dir_name="$(basename "${_f}" .zip)"
        # if the zip contains the directory, unzip to current dir, otherwise unzip to the directory
        if unzip -l "${_f}" | grep -q "${_dir_name}"; then
            unzip "${_f}" -x "*/nexus.huggingface.xet.presigned_url.sweep-*.log" "__MACOSX/*"
        else
            unzip -d "${_dir_name}" "${_f}" -x "*/nexus.huggingface.xet.presigned_url.sweep-*.log" "__MACOSX/*"
        fi || return $?
    done
}

function unzip_excl() {
    local __doc__="unzip one zip but exclude some files"
    local _zip_file="${1}"
    local _excl_regex="${2}"    # Used against "unzip -l" output. Example: "^\s*\d{10,} .+audit" for excluding large audit.
    # Generate -x option for unzip
    unzip -l "${_zip_file}" | rg "${_excl_regex}" > /tmp/unzip_excl_$$.txt
    local _excl_files=($(awk '{print $4}' /tmp/unzip_excl_$$.txt))
    local _excl_opts="\"*/nexus.huggingface.xet.presigned_url.sweep-*.log\" \"__MACOSX/*\""
    for _f in "${_excl_files[@]}"; do
        [ -n "${_f}" ] && _excl_opts="${_excl_opts} \"${_f}\""
    done
    local _cmd="unzip \"${_zip_file}\" -x ${_excl_opts}"
    # Ask if it's OK to proceed if there are many files to exclude
    echo "In addition to the default, excluding below files as well." >&2
    echo "--------------------------------------------------------" >&2
    cat /tmp/unzip_excl_$$.txt >&2
    echo "--------------------------------------------------------" >&2
    echo "Proceed? (y/n): " >&2
    read -r _answer
    if [[ ! "${_answer}" =~ ^[Yy]$ ]]; then
        echo "Aborted." >&2
        return 1
    fi
    eval "${_cmd}"
}

function random_list() {
    eval "IFS=\" \" read -a _list <<< \"${1}\""
    local _rand=$(($RANDOM % ${#_list[@]}))
    echo "${_list[${_rand}]}"
}

function count_size() {
    local _path="${1:-"."}"
    local _filter="${2:-"*"}"
    # $1/1024/1024 for MB
    find ${_path%/} -type f -name "${_filter}" -printf '%s\n' | awk '{ c+=1;s+=$1 }; END { print "count:"c", size:"s" bytes" }'
}

function datems() {
    local _cmd="date"
    type gdate &>/dev/null && _cmd="gdate"
    ${_cmd} +"%F %T.%3N"
}
# eg: date_calc "17:15:02.123 -262.708 seconds" or " 30 days ago"
function date_calc() {
    local _d_opt="$1"
    local _d_fmt="${2:-"%Y-%m-%d %H:%M:%S.%3N"}" #%d/%b/%Y:%H:%M:%S
    local _cmd="date"
    which gdate &>/dev/null && _cmd="gdate"
    ${_cmd} -u +"${_d_fmt}" -d"${_d_opt}"
}
#eg: time_calc_ms "02:30:00" 39381000 to add milliseconds to the hh:mm:ss
function time_calc_ms() {
    local _time="$1" #hh:mm:ss.sss
    local _ms="$2"
    local _sec=$(bc <<<"scale=3; ${_ms} / 1000")
    if [[ ! "${_sec}" =~ ^[+-] ]]; then
        _sec="+${_sec}"
    fi
    date_calc "${_time} ${_sec} seconds"
}
# Obfuscate string (encode/decode)
# How-to: echo -n "your secret word" | obfuscate "your salt"
function obfuscate() {
    local _salt="$1"
    # -pbkdf2 does not work with 1.0.2 on CentOS. Should use -aes-256-cbc?
    # 2>/dev/null to hide WARNING : deprecated key derivation used.
    openssl enc -aes-128-cbc -md sha256 -salt -pass pass:"${_salt}" 2>/dev/null
}
# cat /your/secret/file | deobfuscate "your salt"
function deobfuscate() {
    local _salt="$1"
    openssl enc -aes-128-cbc -md sha256 -salt -pass pass:"${_salt}" -d 2>/dev/null
}
# Merge split/multiple zip files to one file
function merge_zips() {
    local _first_file="$1"
    zip -FF ${_first_file} --output ${_first_file%.*}.merged.zip
}
# head and tail of one file or multiple files "aaaa-*.log" (need quotes)
function head_tail() {
    for _f in "$@"; do
        echo "# ${_f}" >&2
        _head_tail "${_f}" "1"
    done
}
function _head_tail() {
    local _f="$1"
    local _n="${2:-"1"}"
    if [[ "${_f}" =~ \.(log|csv) ]]; then
        local _tac="tac"
        which gtac &>/dev/null && _tac="gtac"
        rg '(^\d\d\d\d-\d\d-\d\d|\d\d.[a-zA-Z]{3}.\d\d\d\d).\d\d:\d\d:\d\d' -m ${_n} ${_f}
        ${_tac} ${_f} | rg '(^\d\d\d\d-\d\d-\d\d|\d\d.[a-zA-Z]{3}.\d\d\d\d).\d\d:\d\d:\d\d' -m ${_n}
    else
        head -n ${_n} "${_f}"
        tail -n ${_n} "${_f}"
    fi
}
# Handy to check f_threads analysed / separated files
function tail_head() {
    local _glob="$1" # NOTE: need double quotes
    local _tn="${2:-"1"}"
    local _hn="${3:-"${_tn}"}"
    ls -1 ${_glob} | while read -r _f; do
        echo "==> ${_f} <=="
        tail -n ${_tn} "${_f}" | head -n ${_hn}
        echo " "
    done
}
# To display every Nth line from a file
function every_Nth() {
    local _Nth="$1"
    local _file="$2"
    awk "NR % ${_Nth} == 0" "${_file}"
}
# Run specific command X times parallely with Y concurrency
function multiexec() {
    local _cmd="$1"
    local _ttl="${2:-"1"}" # How many times
    local _con="${3:-"1"}" # Concurrency
    echo "$(seq 1 ${_ttl})" | xargs -I{} -P${_con} -t sh -c "${_cmd}"
}
# monitorexec ./db-migrator-2025-02-17T14-23.log "low heap memory" "jmap -dump:format=b,file=./db-mig_$(date +"%Y%m%d%H%M%S").hprof $PID" 5
function monitorexec() {
    local _file="$1"
    local _regex="$2"
    local _cmd="$3"
    local _how_many="${4:-"1"}"
    for _i in $(seq 1 ${_how_many}); do
        tail -n -1 -F "${_file}" | grep --line-buffered -m1 -E "${_regex}" && eval "${_cmd}"
        echo "# [$(date +'%Y-%m-%d %H:%M:%S')] ${_i} : '${_cmd}'"
        sleep 1
    done
}
# make a directory and cd
function mcd() {
    local _path="$1"
    mkdir "${_path}"
    cd "${_path}"
}
function jsondiff() {
    # alternative https://json-delta.readthedocs.io/en/latest/json_diff.1.html
    local _f1="$(basename $1 .json)_1.json"
    local _f2="$(basename $2 .json)_2.json"
    local _use_vimdiff="$3"
    if type sortjson &>/dev/null; then
        # curl -o /usr/local/bin/sortjson -L "https://github.com/hajimeo/samples/raw/master/misc/sortjson_$(uname)_$(uname -m)"
        sortjson "$1" "/tmp/${_f1}" || return $?
        sortjson "$2" "/tmp/${_f2}" || return $?
    else
        # NOTE: python one doesn't look like sorting recursively
        python3 -c "import sys,json;print(json.dumps(json.load(open('${1}')), indent=4, sort_keys=True))" >"/tmp/${_f1}" || return $?
        python3 -c "import sys,json;print(json.dumps(json.load(open('${2}')), indent=4, sort_keys=True))" >"/tmp/${_f2}" || return $?
    fi
    if [[ "${_use_vimdiff}" =~ ^[yY] ]]; then
        # sometimes vimdiff crush and close the terminal
        bash -c "vimdiff \"/tmp/${_f1}\" \"/tmp/${_f2}\"" 2>/tmp/vimdiff.err
    else
        diff -w -y --suppress-common-lines "/tmp/${_f1}" "/tmp/${_f2}"
    fi
}
function xmldiff() {
    python3 -c "import sys,xmltodict,json;print(json.dumps(xmltodict.parse(open(sys.argv[1]).read()), indent=4, sort_keys=True))" $1 >/tmp/xmldiff1_$$.json || return $?
    python3 -c "import sys,xmltodict,json;print(json.dumps(xmltodict.parse(open(sys.argv[1]).read()), indent=4, sort_keys=True))" $2 >/tmp/xmldiff2_$$.json || return $?
    if type mvimdiff; then
        mvimdiff /tmp/xmldiff1_$$.json /tmp/xmldiff2_$$.json
    else
        bash -c "vimdiff /tmp/xmldiff1_$$.json /tmp/xmldiff2_$$.json"
    fi 2>/tmp/vimdiff.err
}
# Convert yml|yaml file to a sorted json. Can be used to validate yaml file
function yaml2json() {
    local _yaml_file="${1}"
    # pyyaml doesn't like ********
    cat "${_yaml_file}" | sed 's/\*\*+/__PASSWORD__/g' | python3 -c 'import sys, json, yaml
try:
    print(json.dumps(yaml.safe_load(sys.stdin), indent=4, sort_keys=True))
except yaml.YAMLError as e:
    sys.stderr.write(e+"\n")
'
}
# surprisingly it's not easy to trim|remove all newlines with bash
function rmnewline() {
    python3 -c 'import sys
for l in sys.stdin:
   sys.stdout.write(l.rstrip("\n"))'
}
# Find recently modified (log) files
function find_recent() {
    local _dir="${1}"
    local _file_glob="${2:-"*.log"}"
    local _follow_symlink="${3}"
    local _base_dir="${4:-"."}"
    local _mmin="${5-"-60"}"
    if [ ! -d "${_dir}" ]; then
        _dir=$(if [[ "${_follow_symlink}" =~ ^(y|Y) ]]; then
            realpath $(find -L ${_base_dir%/} -type d \( -name log -o -name logs \) | tr '\n' ' ') | sort | uniq | tr '\n' ' '
        else
            find ${_base_dir%/} -type d \( -name log -o -name logs \) | tr '\n' ' '
        fi 2>/dev/null | tail -n1)
    fi
    [ -n "${_mmin}" ] && _mmin="-mmin ${_mmin}"
    if [[ "${_follow_symlink}" =~ ^(y|Y) ]]; then
        realpath $(find -L ${_dir} -type f -name "${_file_glob}" ${_mmin} | tr '\n' ' ') | sort | uniq | tr '\n' ' '
    else
        find ${_dir} -type f -name "${_file_glob}" ${_mmin} | tr '\n' ' '
    fi
}
# Tail recently modified log files
function tail_logs() {
    local _log_dir="${1}"
    local _log_file_glob="${2:-"*.log"}"
    tail -n20 -f $(find_recent "${_log_dir}" "${_log_file_glob}")
}
# Grep only recently modified files (TODO: should check if ggrep or rg is available)
function grep_logs() {
    local _search_regex="${1}"
    local _log_dir="${2}"
    local _log_file_glob="${3:-"*.log"}"
    local _grep_opts="${4:-"-IrsP"}"
    grep ${_grep_opts} "${_search_regex}" $(find_recent "${_log_dir}" "${_log_file_glob}")
}
# prettify any strings by checkinbg braces
function prettify() {
    local _str="$1"
    local _pad="${2-"    "}"
    #local _oneline="${3:-Y}"
    #[[ "${_oneline}" =~ ^[yY] ]] && _str="$(echo "${_str}" | tr -d '\n')"
    # TODO: convert to pyparsing (or think about some good regex)
    python3 -c "import sys
s = '''${_str}''';n = 0;p = '${_pad}';f = False;
if len(s) == 0:
    for l in sys.stdin:
        s += l
i = 0;
while i < len(s):
    if s[i] in ['(', '[', '{']:
        if (s[i] == '(' and s[i + 1] == ')') or (s[i] == '[' and s[i + 1] == ']') or (s[i] == '{' and s[i + 1] == '}'):
            sys.stdout.write(s[i] + s[i + 1])
            i += 1
        else:
            n += 1
            sys.stdout.write(s[i] + '\n' + (p * n))
            f = True
    elif s[i] in [',']:
        sys.stdout.write(s[i] + '\n' + (p * n))
        f = True
    elif s[i] in [')', ']', '}']:
        n -= 1
        sys.stdout.write('\n' + (p * n) + s[i])
    else:
        sys.stdout.write(s[i])
    if f:
        if (i + 1) < len(s) and s[i + 1] == ' ' and ((i + 2) < len(s) and s[i + 2] != ' '):
            i += 1
    f = False
    i += 1
print('')"
}
# from https://stackoverflow.com/questions/54920113/calculate-average-execution-time-of-a-program-using-bash
function avg_time() {
    #
    # usage: avg_time n command ...
    #
    n=$1
    shift
    (($# > 0)) || return # bail if no command given
    for ((i = 0; i < n; i++)); do
        { time -p "$@" &>/dev/null; } 2>&1 # ignore the output of the command
        # but collect time's output in stdout
    done | awk '
        /real/ { real = real + $2; nr++ }
        /user/ { user = user + $2; nu++ }
        /sys/  { sys  = sys  + $2; ns++}
        END    {
                 if (nr>0) printf("real %f\n", real/nr);
                 if (nu>0) printf("user %f\n", user/nu);
                 if (ns>0) printf("sys %f\n",  sys/ns)
               }'
}
# convert .mov file to .gif. Require: brew install ffmpeg
function mov2gif() {
    local _in="$1"
    local _out="$2"
    local _width="${3:-1024}"
    local _fps="${4:-10}"
    local _speed="${5}" # TODO: not working
    # based on https://gist.github.com/dergachev/4627207
    [ -z "${_out}" ] && _out="$(basename "${_in}" ".mov").gif"
    #ffmpeg -i "${_in}" -vf "fps=${_fps},scale=${_width}:-1:" -f gif - | gifsicle --optimize=3 --delay=5 >"${_out}"
    local _ffmpeg_cmd="ffmpeg -i \"${_in}\" -vf \"fps=${_fps},scale=${_width}:-1:flags=lanczos,split[s0][s1];[s0]palettegen[p];[s1][p]paletteuse\" -f gif -loop -1 \"${_out}\""
    if [ -n "${_speed}" ]; then
        _ffmpeg_cmd="${_ffmpeg_cmd} -vf \"setpts=PTS/${_speed}\" -af \"atempo=${_speed}\""
    fi
    eval "${_ffmpeg_cmd}"
}
# Grep STDIN with \d\d\d\d-\d\d-\d\d.\d\d:\d (upto 10 mins) and pass to bar_chart
function bar() {
    local _time_regex="${1}" # Below line was intentional as \ will be removed in ":-"
    local _file="${2}"
    [ -z "${_time_regex}" ] && _time_regex="\d\d:\d"
    #ggrep -oP "${_datetime_regex}" | sed 's/ /./g' | bar_chart.py
    rg "(^\"?20\d\d-\d\d-\d\d|\"timestamp\":\"20\d\d-\d\d-\d\d|\d\d.[A-Z][a-z]{2}.20\d\d|\"date\":\"20\d\d-\d\d-\d\d|^\[20\d\d-\d\d-\d\d).${_time_regex}" -o ${_file} | sed 's/ /./g' | bar_chart.py
}
# Start Jupyter Lab as service
function jpl() {
    local _dir="${1:-"."}"
    local _kernel_timeout="${2-10800}"
    local _shutdown_timeout="${3-115200}"

    local _conf="$HOME/.jupyter/jpl_tmp_config.py"
    local _log="/tmp/jpl_${USER}_$$.out"
    if [ ! -d "$HOME/.jupyter" ]; then mkdir "$HOME/.jupyter" || return $?; fi
    >"${_conf}"
    [[ "${_kernel_timeout}" =~ ^[0-9]+$ ]] && echo "c.MappingKernelManager.cull_idle_timeout = ${_kernel_timeout}" >>"${_conf}"
    [[ "${_shutdown_timeout}" =~ ^[0-9]+$ ]] && echo "c.NotebookApp.shutdown_no_activity_timeout = ${_shutdown_timeout}" >>"${_conf}"

    echo "Redirecting STDOUT / STDERR into ${_log}" >&2
    nohup jupyter lab --ip=$(hostname -I | cut -d ' ' -f1) --no-browser --config="${_conf}" --notebook-dir="${_dir%/}" 2>&1 | tee "${_log}" | grep -m1 -oE "http://$(hostname -I | cut -d ' ' -f1):.+token=.+" &
}
# MITM proxy
function mitmProxy() {
    local _fport="${1:-"8080"}"
    local _bhost="${2:-"localhost"}"
    local _port="${3:-"${_fport}"}"
    local _node="${4:-"/tmp/mitmpipe_$$"}"
    [ -e "${_node}" ] || mknod "${_node}" p # creates a FIFO
    #nc -k -l ${_fport} 0<${_node} | tee -a ./in_$$.dump | nc "${_bhost}" ${_port} | tee -a ./out_$$.dump 1>${_node}
    nc -k -l ${_fport} 0<${_node} | tee >(LC_CTYPE=C tr -cd '[:print:]\n' >>./in_$$.dump) | nc "${_bhost}" ${_port} | tee >(LC_CTYPE=C tr -cd '[:print:]\n' >>./out_$$.dump) 1>${_node}
}
# Mac only: Start Google Chrome in incognito with proxy
function chromep() {
    local _host_port="${1:-"192.168.6.163:28081"}"
    local _url=${2}
    local _port=${3:-28081}

    local _host="${_host_port}"
    if [[ "${_host_port}" =~ ^([a-zA-Z0-9.-]+):([0-9]+)$ ]]; then
        _host="${BASH_REMATCH[1]}"
        _port="${BASH_REMATCH[2]}"
    fi
    [ ! -d $HOME/.chromep/${_host}_${_port} ] && mkdir -p $HOME/.chromep/${_host}_${_port}
    [ -n "${_url}" ] && [[ ! "${_url}" =~ ^http ]] && _url="http://${_url}"
    #nohup "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" --user-data-dir=$HOME/.chromep/${_host}_${_port} --proxy-server="socks5://${_host}:${_port}" ${_url} &>/tmp/chrome.out &
    open -na "Google Chrome" --args --user-data-dir=$HOME/.chromep/${_host}_${_port} --proxy-server=socks5://${_host}:${_port} ${_url}
    echo 'open -na "Google Chrome" --args --user-data-dir=$(mktemp -d) --proxy-server=socks5://'${_host}':'${_port}' '${_url}
}
# Add route to dockerhost to access containers directly
function r2dh() {
    local _dh="${1}"                                                                         # docker host IP or L2TP 10.0.1.1
    local _network_addrs="${2:-"172.17.0.0 172.18.0.0 172.17.100.0 10.1.25.0 10.152.183.0"}" # last one is for K8s pods
    [ -z "${_dh}" ] && _dh="$(ifconfig ppp0 | grep -oE 'inet .+' | awk '{print $4}')" 2>/dev/null
    [ -z "${_dh}" ] && _dh="dh1.standalone.localdomain"

    # My home network custom setting (TODO: should not use ping)
    #if ping -Q -t1 -c1 192.168.42.129 &>/dev/null; then
    #    sudo route delete -net 192.168.1.0/24 &>/dev/null
    #    sudo route add -net 192.168.1.0/24 192.168.42.129
    #fi
    # If geteway is unreachable, shouldn't update the route
    ping -Q -t1 -c1 ${_dh} || return $?

    for _addr in ${_network_addrs}; do
        if [ "Darwin" = "$(uname)" ]; then
            # NOTE: Always using /24 because L2TP VPN assigns IP 172.31.0.x to this PC
            sudo route delete -net ${_addr}/24 &>/dev/null
            sudo route add -net ${_addr}/24 ${_dh}
        elif [ "Linux" = "$(uname)" ]; then
            sudo ip route del ${_addr}/24 &>/dev/null
            sudo route add -net ${_addr}/24 gw ${_dh} ens3
        else # Assuming windows (cygwin)
            route delete ${_addr} &>/dev/null
            route add ${_addr} mask 255.255.255.0 ${_dh}
        fi
    done
}
function sshs() {
    local _user_at_host="$1"
    local _session_name="${2}"
    local _cmd="screen -r || screen -ls"
    if [ -n "${_session_name}" ]; then
        _cmd="screen -x ${_session_name} || screen -s -/bin/bash -S ${_session_name}"
    else
        # if no session name specified, tries to attach it anyway (if only one session, should work)
        _cmd="screen -x || screen -x $USER || screen -s -/bin/bash -S $USER"
    fi
    ssh ${_user_at_host} -t ${_cmd}
}
# sshfs -o uid=$UID,gid=$UID,umask=000,reconnect,follow_symlinks $USER@$(echo ${SSH_CONNECTION} | cut -d" " -f1):/Users/$USER/IdeaProjects $HOME/IdeaProjects
function ssh_remote_mount() {
    local _user="${1:-"$USER"}"
    local _src="${2:-"/Users/${_user}"}" # expecting Mac...
    local _tgt="${3}"
    [ -z "${SSH_CONNECTION}" ] && return 1
    local _remote_host="$(echo ${SSH_CONNECTION} | cut -d" " -f1)"
    [ -z "${_tgt}" ] && _tgt="$HOME/mnt/${_remote_host}"
    if [ ! -d "${_tgt}" ]; then
        mkdir -v -p -m 777 ${_tgt} || return $?
    fi
    eval sshfs -o uid=$UID,umask=002,reconnect,follow_symlinks ${_user}@${_remote_host}:${_src} ${_tgt}
}
# My personal dirty ssh shortcut (cd /var/tmp/share/sonatype/logs/node-nxiq_nxiq)
alias _ssh='ssh $(basename "$PWD" | cut -d"_" -f1)'

# Start PostgreSQL (on Mac)
# NOTE: if 'brew upgraded postgresql', may need to run 'brew postgresql-upgrade-database'
function pgStatus() {
    local _cmd="${1:-"status"}"
    local _pg_data="${2:-"/opt/homebrew/var/postgresql@14"}" #/usr/local/var/postgresql@14
    local _log_path="${3-"${HOME%/}/postgresql.log"}"        # may not have permission on /var/log and /tmp might be small
    local _wal_backup_path="${4:-"$HOME/share/$USER/backups/$(hostname -s)_wal"}"
    #ln -s /Volumes/Samsung_T5/hajime/backups $HOME/share/$USER/backups
    # Check if PostgreSQL is already running
    if [ "${_cmd}" == "start" ] && pg_ctl -D ${_pg_data} status; then
        echo "PostgreSQL is already running."
        return 0
    fi

    if [[ "${_cmd}" =~ start$ ]]; then  # start and restart
        if [ -n "${_log_path}" ] && [ -s "${_log_path}" ]; then
            echo -n >${_log_path}
        fi
        if [ -d "${_wal_backup_path%/}" ]; then
            find ${_wal_backup_path%/} -type f -mtime +2 -delete 2>/dev/null & # -print
        fi
    fi

    if [ -n "${_log_path}" ]; then
        pg_ctl -D ${_pg_data} -l ${_log_path} ${_cmd}
    else
        pg_ctl -D ${_pg_data} ${_cmd}
    fi || return $?

    export PGDATA="${_pg_data}"
    if [ -d "${_pg_data}" ]; then
        du -sh ${_pg_data%/} 2>/dev/null
    fi
    # To connect: psql template1
    # If 'The data directory was initialized by PostgreSQL version', then brew postgresql-upgrade-database
    # and also check postgresql.conf : listen_addresses
}

# Start a dummy web server for webhook POST receiver
# TODO: PUT is not working because of 0 content length (which is for POST), and can't kill on Mac
function ncWeb() {
    local _port="${1:-"2222"}"
    local _http_status="${2:-"200 OK"}" # 400 Bad Request
    local _last_mod="$(type gdate &>/dev/null && gdate --rfc-2822 || date --rfc-2822)" || return $?
    while true; do
        echo -e "HTTP/1.1 ${_http_status}\nDate: $(type gdate &>/dev/null && gdate --rfc-2822 || date --rfc-2822)\nServer: ncWeb\nLast-Modified: ${_last_mod}\nContent-Length: 0\n\n" | nc -v -v -n -l ${_port} || break # can't remember why -p was used
        echo -e "\n"
    done
}

# When this method is changed, update golang/README.md
#GO_SKIP_TESTS=Y GO_BUILD_OPTS="-mod=readonly" goBuild
function goBuild() {
    local __doc__="Go build for multiple OS/Arch. Use GO_SKIP_TESTS and GO_BUILD_OPTS to skip tests and pass options."
    local _goFile="$1"
    local _name="$2"
    local _destDir="${3:-"$HOME/IdeaProjects/samples/misc"}"
    local _opts="${4-"${GO_BUILD_OPTS}"}" # -mod=readonly
    if [ -z "${_name}" ]; then
        if [ -z "${_goFile}" ]; then
            _name="$(basename "${PWD}" | tr '[:upper:]' '[:lower:]')"
        else
            _name="$(basename "${_goFile}" ".go" | tr '[:upper:]' '[:lower:]')"
        fi
    fi
    # Use (probably) latest Go installed by Homebrew
    if [ -d /opt/homebrew/opt/go/libexec ] && [ "$GOROOT" != "/opt/homebrew/opt/go/libexec" ]; then
        export GOROOT=/opt/homebrew/opt/go/libexec
    fi
    if [ -f ./go.mod ]; then
        go mod tidy || return $? # go get -v -t -u all && go mod tidy
    else
        echo "# No ./go.mod file found, so no 'go mod tidy'" >&2
    fi

    if [[ "${GO_SKIP_TESTS}" =~ ^[yY] ]]; then
        echo "# Skipping tests ..." >&2
    else
        echo "# Starting 'go vet' at $(date)" >&2
        go vet ./... || return $?
        echo "# Starting tests at $(date)" >&2
        # Saving into current directory
        go test -coverprofile=./coverage.out || return $?
        go tool cover -func=./coverage.out
        echo "" >&2
    fi
    echo "# Compiling at $(date)" >&2
    # '-gcflags=-trimpath=$GOPATH' is for removing the local path in the Panic stack trace
    env GOOS=darwin GOARCH=arm64 go build -trimpath -o "${_destDir%/}/${_name}_Darwin_arm64" ${_opts} ${_goFile} || return $?
    env GOOS=linux GOARCH=amd64 go build -trimpath -o "${_destDir%/}/${_name}_Linux_x86_64" ${_opts} ${_goFile} &
    env GOOS=linux GOARCH=arm64 go build -trimpath -o "${_destDir%/}/${_name}_Linux_aarch64" ${_opts} ${_goFile} &
    #env GOOS=darwin GOARCH=amd64 go build -trimpath -o "${_destDir%/}/${_name}_Darwin_x86_64" ${_opts} ${_goFile} &
    env GOOS=windows GOARCH=amd64 go build -trimpath -o "${_destDir%/}/${_name}_Windows_x86_64" ${_opts} ${_goFile} &
    env GOOS=windows GOARCH=arm64 go build -trimpath -o "${_destDir%/}/${_name}_Windows_arm64" ${_opts} ${_goFile} &
    wait
    echo "" >&2
    find "${_destDir%/}" -type f -name "${_name}_*" -mmin -1 >&2
    echo "# curl -o /usr/local/bin/${_name} -L \"https://github.com/hajimeo/samples/raw/master/misc/${_name}_\$(uname)_\$(uname -m)\"" >&2
    echo "Completed at $(date) (scan ./go.sum)" >&2
}

function cleanOldDirs() {
    # Currently assuming the directory name starts with nxrm_[0-9] or nxiq_[0-9]
    # Also deleting directory if log file newer than 60 days does not exist
    local _test_dir="${1:-"$HOME/Documents/tests"}"
    local _days="${2:-"90"}"
    local _find="find"
    type gfind &>/dev/null && _find="gfind"
    find ${_test_dir%/} -maxdepth 1 -type d -name 'nxrm_[0-9]*' | while read -r _d; do
        local _dir_name="$(basename "${_d}")"
        if [ -d "${_d%/}/sonatype-work/nexus3/log" ]; then
            local _log_file="$(${_find} "${_d%/}/sonatype-work/nexus3/log" -maxdepth 1 -type f -name '*.log' -mtime -${_days} 2>/dev/null | head -n1)"
            if [ -z "${_log_file}" ]; then
                mv -v ${_d%/} ${_test_dir%/}/to_be_deleted_${_dir_name%/} || return $? # this may fail if to_be_deleted_${_d%/} exists
            fi
        fi
    done
    find ${_test_dir%/} -maxdepth 1 -type d -name 'nxiq_[0-9]*' | while read -r _d; do
        local _dir_name="$(basename "${_d}")"
        local _log_dir="$(${_find} "${_d%/}" -maxdepth 3 -type d -name 'log' 2>/dev/null | head -n1)"
        if [ -d "${_log_dir}" ]; then
            local _log_file="$(${_find} "${_log_dir%/}" -maxdepth 1 -type f -name '*.log' -mtime -${_days} 2>/dev/null | head -n1)"
            if [ -z "${_log_file}" ]; then
                mv -v ${_d%/} ${_test_dir%/}/to_be_deleted_${_dir_name%/} || return $? # this may fail if to_be_deleted_${_d%/} exists
            fi
        fi
    done
    #find ${_test_dir%/} -maxdepth 1 -type d -name 'to_be_deleted_*' | while read -r _d; do
    #    [[ "${_d}" =~ /to_be_deleted_(.+)$ ]] || continue
    #    mv -v ${_d%/} ${_test_dir%/}/${BASH_REMATCH[1]} || return $?
    #done
}

function cleanOldDBs() {
    # requires rg (ripgrep)
    # Currently assuming the DB name starts with 'nxrm|nxiq|rm|iq' and the directory name starts with 'nxrm_[0-9]' or 'nxiq_[0-9]'
    local _test_dir="${1:-"$HOME/Documents/tests"}"
    local _check_db_pfx="${2:-"nx(rm|iq)"}"
    psql --csv -t -l | rg "^${_check_db_pfx}[^,]+" -o >/tmp/${FUNCNAME[0]}_in_db_$$.out || return $?
    rg '^jdbcUrl=.+/(rm|nxrm)([^/\?]+)' -o -r '$1$2' --no-filename ${_test_dir%/}/nxrm_[0-9]*/sonatype-work/nexus3/etc/fabric/nexus-store.properties >/tmp/${FUNCNAME[0]}_nxrm_$$.out || return $?
    if [ ! -s "/tmp/${FUNCNAME[0]}_nxrm_$$.out" ]; then
        echo "ERROR /tmp/${FUNCNAME[0]}_nxrm_$$.out can't be empty" >&2
        return 1
    fi
    rg '^database:' -A6 --no-filename ${_test_dir%/}/nxiq_[0-9]*/config.yml | rg '^\s+name:\s*(iq|nxiq)([^/\?]+)' -o -r '$1$2' >>/tmp/${FUNCNAME[0]}_nxiq_$$.out || return $?
    if [ ! -s "/tmp/${FUNCNAME[0]}_nxiq_$$.out" ]; then
        echo "ERROR /tmp/${FUNCNAME[0]}_nxiq_$$.out can't be empty" >&2
        return 1
    fi
    grep -vxFf <(cat /tmp/${FUNCNAME[0]}_nxrm_$$.out /tmp/${FUNCNAME[0]}_nxiq_$$.out) /tmp/${FUNCNAME[0]}_in_db_$$.out | while read -r _db; do
        # Currently hard-coded to skip some databases
        if [[ "${_db}" =~ (sptboot|filelisttest|large|latest) ]]; then
            continue
        fi
        local _sql="ALTER DATABASE \"${_db}\" RENAME TO \"to_be_deleted_${_db}\""
        echo "# Executing ${_sql}" >&2
        psql -c "${_sql}" || return $?
    done
    # To restore/revert
    #psql --csv -t -l | rg -i "^to_be_deleted_([^,]+)" -o -r '$1' | xargs -I{} -t psql -c "ALTER DATABASE to_be_deleted_{} RENAME TO {}"

    # Blow is bad because extracted files may have old dates
    #${_find} "${_test_dir%/}" -type f -mtime +120 -delete 2>/dev/null
    #${_find} ${_test_dir%/}/* -type d -mtime +2 -empty -print -delete
    echo "# DELETE statements for Not updated databases and above databases:" >&2
    #psql -d template1 -tAc "SELECT 'DROP DATABASE '||datname||';    -- '||pg_database_size(datname)||' bytes' FROM pg_stat_database WHERE datname NOT IN ('', 'template0', 'template1', 'postgres', CURRENT_USER) AND stats_reset < (now() - interval '60 days') ORDER BY stats_reset"
    psql -d template1 -tAc "SELECT 'DROP DATABASE \"'||datname||'\";    -- '||pg_database_size(datname)||' bytes' FROM pg_stat_database WHERE datname ilike 'to_be_deleted_%' ORDER BY datname" | tee ${_test_dir%/}/to_be_deleted_dbs.sql
    #psql -tAc "SELECT datname FROM pg_database WHERE datname LIKE 'to_be_deleted_%'" | while read -r _db; do psql -d template1 -c "DROP DATABASE ${_db}" || break; done
    echo "" >&2
    echo "# Top 10 large databases" >&2
    # not using pg_size_pretty() for now
    psql -d template1 -c "SELECT datname AS database_name, pg_database_size(datname) AS bytes FROM pg_database ORDER BY 2 DESC LIMIT 10;"
}

function listLargeDirs() {
    local _src="${1:-"/Volumes/Samsung_T5/hajime/cases"}"
    local _n="${2:-"20"}"
    local _du="du"
    type gdu &>/dev/null && _du="gdu"
    ${_du} -ahx -d1 ${_src} | sort -hr | rg '^\s*[0-9\.]+G\s' | head -n "${_n}" | while read -r _size_dir; do
        if [[ "${_size_dir}" =~ ^[[:space:]]*([0-9\.]+G)[[:space:]]+(.+)/([^/]+) ]]; then
            local _size="${BASH_REMATCH[1]}"
            local _parent_dir="${BASH_REMATCH[2]}"
            local _dir_name="${BASH_REMATCH[3]}"
            local _url=""
            if [[ "${_dir_name}" =~ ^[0-9][0-9][0-9][0-9][0-9][0-9] ]]; then
                _url="https://sonatype.zendesk.com/agent/tickets/${_dir_name}"
            fi
            echo -e "${_size}\t$(ls -dl "${_parent_dir}/${_dir_name}" | cut -d' ' -f9-)\t${_url}"
        fi
    done
}

function gDrivePull() {
    local gd_backup_dir="${1:-"$HOME/Documents/sonatype"}"

    # May not need to do this for now as AI may not be good at processing PDFs
    echo "INFO: rsync-ing PDFs from remote to local..." >&2
    touch ${gd_backup_dir%/}/kbs/.last_sync_start
    if ! rsync -av "$HOME/Google Drive/My Drive/work/sonatype/"*.pdf ${gd_backup_dir%/}/kbs/ > /tmp/gDrivePull_rsync.out 2>&1; then
        echo "ERROR: rsync failed. Check /tmp/gDrivePull_rsync.out for details." >&2
        return 1
    fi
    if type pdf2md &>/dev/null; then
        find ${gd_backup_dir%/}/kbs -type f -name '*.pdf' -newer ${gd_backup_dir%/}/kbs/.last_sync_start | while read -r _pdf; do
            echo "INFO: Converting ${_pdf} to Markdown..." >&2
            pdf2md "${_pdf}" "" "Y" || echo "WARNING: Failed to convert ${_pdf} to Markdown." >&2
        done
    else
        echo "WARNING: pdf2md not found. Skipping PDF to Markdown conversion." >&2
    fi

    echo "INFO: rclone-ing gDocs from remote to local..." >&2
    if ! rclone sync hajime-drive:"My Notes" ${gd_backup_dir%/}/gdocs_stared -P --drive-export-formats md,html,txt > /tmp/gDrivePull_rclone.out 2>&1; then
        echo "ERROR: rclone failed. Check /tmp/gDrivePull_rclone.out for details (or 'rclone config reconnect hajime-drive:')" >&2
        return 1
    fi
    echo "INFO: Removing data:image from gDocs Markdown files..." >&2
    python3 -c '
import glob, re
for path in glob.glob("'${gd_backup_dir%/}'/gdocs_stared/**/*.md", recursive=True):
    with open(path, "r", encoding="utf-8", errors="ignore") as f:
        text = f.read()
    cleaned = re.sub(r"!\[([^\]]*)\]\(data:image/[^)]+\)", r"[Image: \1]", text)
    cleaned = re.sub(r"^\[[^\]]+\]:\s*<?data:image/[^\s>]+>?\s*$", "", cleaned, flags=re.MULTILINE)
    if len(cleaned) != len(text):
        with open(path, "w", encoding="utf-8") as f:
            f.write(cleaned)
'
}

function updateLocalIndex() {
    local gd_backup_dir="${1:-"$HOME/Documents/sonatype"}"

    if type zg &>/dev/null && zg --server status | grep -q -w 'ready'; then
        cd "${gd_backup_dir}" || return $?
        # Somehow -T pdf does not work.
        echo "# Running zg --index on ${gd_backup_dir} ..." >&2
        zg --index --glob '!**/*.pdf' --embedding local/potion-retrieval-32m
        local _rc=$?
        cd - &>/dev/null
        if [ ${_rc} -ne 0 ]; then
            echo "# ERROR: 'zg --index' on ${gd_backup_dir} failed with exit code ${_rc}" >&2
            #return ${_rc}
        fi
    else
        echo "# WARN: zg is not ready. Skipping 'zg --index' for ${gd_backup_dir} ..." >&2
    fi

    if [ -d "${gd_backup_dir}/.lancedb" ]; then
        echo "# Syncing ${gd_backup_dir} to local RAG database ..." >&2
        BASE_DIR="${gd_backup_dir}" DB_PATH="${gd_backup_dir}/.lancedb" IGNORE_PATHS='["AGENTS.md", "**/*.pdf", ".lancedb/**"]' npx mcp-local-rag sync "${gd_backup_dir}"
    else
        echo "# WARN: No local RAG database found in ${gd_backup_dir}. Skipping local RAG sync." >&2
    fi
}

#_RSYNC_DRY_RUN=Y syncGitReposWithRemotePC
function syncGitReposWithRemotePC() {
    local _remote_host="${1:-"${REMOTE_MAC}"}"
    local _remote_user="${2:-"${USER}"}"
    local _repo_rel_path="${3:-"IdeaProjects/samples"}"
    local _local_base_dir="${4:-"$HOME"}"
    local _rsync_exclude="${5:-"--exclude .idea --exclude .git --exclude .zvec-grep"}"
    local _no_git_pull="${6:-"${_NO_GIT_PULL}"}"
    local _dry_run="${7:-"${_RSYNC_DRY_RUN}"}"
    if [ -z "${_remote_host}" ]; then
        echo "ERROR: Remote host is not specified. Please provide a remote host or set REMOTE_AI_HOST environment variable." >&2
        return 1
    fi
    # Check if the remote is reachable
    if ssh -q -o ConnectTimeout=3 ${_remote_host} exit &>/dev/null; then
        echo "# '${_remote_host}' is reachable. Starting rsync." >&2
    else
        echo "# '${_remote_host}' is not reachable. Skipping rsync." >&2
        return 1
    fi
    local _remote_user_host="${_remote_user}@${_remote_host}"
    local _remote_home="$(ssh ${_remote_user_host} 'echo $HOME')"
    if [ -z "${_remote_home%/}" ]; then
        echo "# '${_remote_host}' is not reachable. Skipping rsync." >&2
        return 1
    fi
    local _local_repo_path="${_local_base_dir%/}/${_repo_rel_path%/}"
    local _remote_repo_path="${_remote_home%/}/${_repo_rel_path%/}"

    if [ -n "${_dry_run}" ]; then
        echo "# *** Dry run mode ***" >&2
        _dry_run="-n"
    fi

    local _check_file="$HOME/.${_remote_host}_${_remote_user}_lastlist${_dry_run}.out"
    local _diff_mins="1440" # default 24 hours
    if [ -f "${_check_file}" ]; then
        local _current_ts="$(date +%s)"
        local _last_mod_ts="$(date -r "${_check_file}" +%s 2>/dev/null)"
        _diff_mins="$(((_current_ts - _last_mod_ts) / 60))"
    fi
    echo "" >&2
    echo "# Finding any '-mmin -${_diff_mins}' files in the remote ${_remote_repo_path} and copy (just in case, excluding large files)" >&2
    # Need relative path, so using cd. If dry run, shouldn't touch the previous list file.
    ssh ${_remote_user_host} "cd ${_remote_repo_path} && find . -type f -mmin -${_diff_mins} -size -10M -not -path \"*/.idea/*\" -not -path \"*/.git/*\" -print" >"${_check_file}${_dry_run}" || return $?
    if [ -s "${_check_file}${_dry_run}" ]; then
        for _f in $(cat "${_check_file}${_dry_run}"); do
            if [ ! -s "${_local_repo_path%/}/${_f}" ]; then
                if [ -n "${_dry_run}" ]; then
                    echo "# Found new file: ${_remote_user_host}:${_remote_repo_path%/}/${_f}"
                else
                    # Currently exiting if one file failed to copy
                    scp -C ${_remote_user_host}:${_remote_repo_path%/}/${_f} ${_local_repo_path%/}/${_f} || return $?
                fi
            fi
        done
        if [ -n "${_dry_run}" ]; then
            rm -f "${_check_file}${_dry_run}"
        fi
    fi

    echo "" >&2
    echo "# Rsync ${_local_repo_path%/}/ ${_remote_user_host}:${_remote_repo_path%/}/ ${_rsync_exclude} ${_dry_run}" >&2
    local _delete="--delete"
    if [[ "${_no_git_pull}" =~ ^[yY] ]]; then
        _delete=""
        echo "# WARN: Just in case, not using --delete because no git pull." >&2
    else
        # Execute git fetch and git pull against _local_repo_path.
        if [ -d "${_local_repo_path%/}/.git" ]; then
            echo "# Executing git fetch and git pull in ${_local_repo_path%/}" >&2
            git -C ${_local_repo_path%/} fetch --all && git -C ${_local_repo_path%/} pull || return $?
        else
            echo "# ERROR: Cannot pull as ${_local_repo_path%/} is not a git repository." >&2
            return 1
        fi
    fi
    # may need to add more --exclude
    eval "rsync -Pzau ${_delete} --modify-window=1 ${_rsync_exclude} ${_local_repo_path%/}/ ${_remote_user_host}:${_remote_repo_path%/}/ ${_dry_run}"
    echo "" >&2
    if [ -z "${_dry_run}" ]; then
        # As the below may output misleading information, not running if dry run
        local _backup_dir="/tmp/$(basename ${_local_repo_path%/})_$(date +%Y%m%d%H%M%S)"
        echo "# Rsync ${_remote_user_host}:${_remote_repo_path%/}/ ${_local_repo_path%/}/ ${_rsync_exclude} --backup-dir=${_backup_dir} ${_dry_run}" >&2
        eval "rsync --contimeout=20 -Pzau ${_delete} --backup --backup-dir=${_backup_dir} --modify-window=1 ${_rsync_exclude}" ${_remote_user_host}:${_remote_repo_path%/}/ ${_local_repo_path%/}/ ${_dry_run}
    fi
}

# backup & cleanup Cases (backing up files smaller than 10MB only)
function backupC() {
    local _src="${1:-"$HOME/Documents/cases"}"
    local _ext_backup="${2:-"/Volumes/Samsung_T5/hajime/backups"}"
    local _remote_host="${3:-"${REMOTE_MAC}"}"
    local _find="find"
    type gfind &>/dev/null && _find="gfind"

    if [ -d "$HOME/backup" ]; then
        # vs code / codium extensions
        if which code ]; then
            code --list-extensions | xargs -t -L 1 echo code --install-extension >$HOME/backup/vscode_install_extensions.sh || return $?
        fi
        if type codium &>/dev/null; then
            codium --list-extensions | xargs -t -L 1 echo codium --install-extension >$HOME/backup/vscodium_install_extensions.sh || return $?
        fi

        # If $HOME/.bashrc is not a symlink, then copy to $HOME/backup/bashrc (just in case, not copying if it's empty)
        if [ -s "$HOME/.bashrc" ] && [ ! -L "$HOME/.bashrc" ]; then
            cp -v -f $HOME/.bashrc $HOME/backup/bashrc || return $?
        fi

        # If $HOME/.netrc is not a symlink, then copy to $HOME/backup/netrc (just in case, not copying if it's empty)
        if [ -s "$HOME/.netrc" ] && [ ! -L "$HOME/.netrc" ]; then
            cp -v -f $HOME/.netrc $HOME/backup/netrc || return $?
        fi

        if [ -s "$HOME/.mcps.json" ]; then
            cp -v -f $HOME/.mcps.json $HOME/backup/mcps.json || return $?
        fi

        if type codex &>/dev/null; then
            # Don't want to copy an empty file
            if [ -s "$HOME/.codex/config.toml" ]; then
                cp -v -f $HOME/.codex/config.toml $HOME/backup/codex_config.toml || return $?
            fi
        fi
        if type claude &>/dev/null; then
            if [ -s "$HOME/.claude.json" ]; then    # MCP settings etc.
                cp -v -f $HOME/.claude.json $HOME/backup/claude_config.json || return $?
            fi
            if [ -s "$HOME/.claude/settings.json" ]; then
                cp -v -f $HOME/.claude/settings.json $HOME/backup/claude_settings.json || return $?
            fi
        fi

        if type kubectl &>/dev/null; then
            if [ ! -d "$HOME/backup/kube" ]; then
                mkdir -v -p $HOME/backup/kube
            fi
            rsync -cav $HOME/.kube/*config* $HOME/backup/kube/
        fi

        if [ -s $HOME/.aws/config ]; then
            # Not backing up .aws/credentials
            cp -v -f $HOME/.aws/config $HOME/backup/aws_config || return $?
        fi
        if [ -s /etc/hosts ]; then
            cp -v -f /etc/hosts $HOME/backup/etc_hosts || return $?
        fi
        # Currently not backing up if no ssh directory.
        if [ -d "$HOME/.ssh" ] && [ -d "$HOME/backup/ssh" ]; then
            # not copying symlink as I'm expecting symlinks would be from the "samples" repo
            rsync -cav --no-links "$HOME/.ssh/" "$HOME/backup/ssh" || return $?
        fi

        if [ -s "$HOME/IdeaProjects/m2_settings.xml" ] && [ -d "$HOME/backup/IdeaProjects" ]; then
            cp -v -f $HOME/IdeaProjects/m2_settings*.xml $HOME/backup/IdeaProjects/ || return $?
        fi
    fi


    if [ -s "$HOME/.pyvenv_new/bin/activate" ]; then
        echo "Generating requirements.txt from $HOME/.pyvenv_new/bin/activate ..." >&2
        source $HOME/.pyvenv_new/bin/activate && pip freeze > $HOME/IdeaProjects/samples/misc/requirements.txt
        deactivate &>/dev/null
    fi

    if [ -n "${_remote_host}" ]; then
        echo ""
        echo "#### Synchronising a few Github repositories into '${_remote_host}' ####" >&2
        echo ""
        sync_mac "${_remote_host}"
    fi

    cleanMany

    # Currently updatedb may not index external drive (maybe because exFat?)
    if type updatedb &>/dev/null; then
        #alias of 'updatedb' = sudo FILESYSTEMS="hfs ufs apfs exfat" /usr/libexec/locate.updatedb
        echo ""
        echo "#### Executing updatedb (may ask sudo password) ####" >&2
        echo ""
        updatedb && ls -lh /var/db/locate.database
    fi
}

function cleanMany() {
    local _clean_dirs="${1:-"$HOME/Documents/tests"}"
    local _clean_case_dirs="${2:-"$HOME/Documents/cases"}"
    local _clean_pg_wal_dirs="${3:-"/Volumes/Samsung_T5/hajime/backups"}"

    local _clean_days="60"
    echo ""
    echo "#### Cleaning up old temp/test data (${_clean_days} days) ####" >&2
    echo ""
    if [ -d "${_clean_dirs}" ]; then
        cleanOldDirs "${_clean_dirs}" "${_clean_days}"
        cleanOldDBs "${_clean_dirs}"
    fi

    cleanCases "${_clean_case_dirs}"

    if [ -d "${_clean_pg_wal_dirs}" ]; then
        echo ""
        echo "#### Cleaning up older than 30 days files from ${_clean_pg_wal_dirs} ####" >&2
        echo ""
        # Should backup something to the external backup location?
        #rsync -Pvaz --bwlimit=10240 --max-size=10000k --modify-window=1 --exclude '*_tmp' --exclude '_*' ${_src%/}/ ${_dst%/}/
        local _find="find"
        type gfind &>/dev/null && _find="gfind"
        ${_find} "${_clean_pg_wal_dirs%/}" -maxdepth 1 -type d -name "*_wal" -print0 | xargs -0 -P4 -I{} -t ${_find} {} -type f -mtime +30 -delete
        du -sh "${_clean_pg_wal_dirs%/}"
    fi
}

function cleanCases() {
    local _src="${1:-"$HOME/Documents/cases"}"
    local _find="find"
    type gfind &>/dev/null && _find="gfind"

    if [ ! -d "${_src}" ]; then
        echo "# Source ${_src} is not set nor directory. Ending this function." >&2
        return 1
    fi
    local _trash="$(dirname "$(readlink -f "${_src%/}")")/.Trash"
    if [ ! -d "${_trash}" ]; then
        echo "# Trash directory ${_trash} does not exist. Creating it." >&2
        mkdir -v -p -m 777 ${_trash%/} || return $?
    fi

    local _max_days="21"
    echo ""
    echo "#### Moving up old (${_max_days} days) directories from ${_src} into ${_trash%/}/ ####" >&2
    echo ""
    ## Special: support_tmp directory or .tmp or .out file wouldn't need to backup (not using atime as directory doesn't work)
    # NOTE: xargs may not work with very long file name 'mv: rename {} to ${_trash%/}/{}: No such file or directory', so not using.
    _src="$(realpath "${_src}")" # because find -L ... -delete does not work
    [ -z "${_src%/}" ] && return 12
    # Find directories from the src and if no files newer than ${_max_days} days, then move to trash (no background)
    find ${_src%/} -mindepth 1 -maxdepth 1 -type d -print | xargs -I{} -t -P4 bash -c "find {} -type f -mtime -${_max_days} ! -name '.*' | head -n1 | grep -q -E '.+' || mv {} ${_trash%/}/"
    echo ""
    echo "#### Cleaning up tmp and old+large files from ${_src} ####" >&2
    echo ""
    # Delete empty and tmp/log files/directories
    ${_find} ${_src%/} -type f -mtime +7 -size 0 \( ! -name "._*" \) -delete 2>/dev/null &
    ${_find} ${_src%/} -type d -mtime +14 -name '*_tmp' -delete 2>/dev/null &
    ${_find} ${_src%/} -type f -mtime +14 -name '*.tmp' -delete 2>/dev/null &
    ${_find} ${_src%/} -type f -mtime +60 -name "*.log" -delete 2>/dev/null &
    # Delete large and old files
    ${_find} ${_src%/} -type f -mtime +90 -size +128000k -delete 2>/dev/null &
    #${_find} ${_src%/} -type f -mtime +180 -delete 2>/dev/null &

    jobs -l
    wait

    # Wait then deleting empty directories. NOTE: this find command requires "/*"
    ${_find} ${_src%/}/* -type d -mtime +2 -empty -delete
    wait

    echo ""
    echo "#### Listing any large directories ####" >&2
    echo ""
    if [ "Darwin" = "$(uname)" ]; then
        if type gdu &>/dev/null; then
            #gdu -Shx ${_src} | sort -h | tail -n40
            listLargeDirs "${_src}"
        else
            echo "# mdfind 'kMDItemFSSize > 209715200 && kMDItemContentModificationDate < \$time.now(-2419200)' | LC_ALL=C sort" >&2 # -onlyin "${_src}"
            mdfind 'kMDItemFSSize > 209715200 && kMDItemContentModificationDate < $time.now(-2419200)' | LC_ALL=C sort | rg -v -w 'cases_local' | while read -r _l; do ls -lh "${_l}"; done | sort -k5 -h | tail -n40
        fi
    else
        listLargeDirs "${_src}" 20
        #echo "# du -Shx ${_src} | sort -h | tail -n40" >&2
        #du -Shx ${_src} | sort -h | tail -n40
    fi
    echo ""
    echo "#### ${_trash%/} size ####" >&2
    echo ""
    du -sh ${_trash%/}
}

# accessed time doesn't seem to work with directory, so using _name to check files
#mv_not_accessed "." "30" "*.pom" "Y"
function mv_not_accessed() {
    local _dir="${1:-"."}"
    local _atime="${2:-100}" # 100 days
    local _name="${3}"       # "*.pom"
    local _do_it="${4}"
    # Can't remember why I'm using FUNCNAME[0] (even not FUNCNAME[1] for caller)
    #find -L /tmp -type f -name "${FUNCNAME[0]}_$$.out" -mmin -3 | grep -q "${FUNCNAME[0]}_$$.out"
    if [ -n "${_name}" ]; then
        find ${_dir%/} -amin +${_atime} -name "${_name}" -print0
    else
        find ${_dir%/} -amin +${_atime} -print0
    fi | xargs -0 -n1 -I {} dirname {} | LC_ALL=C sort -r | uniq >/tmp/${FUNCNAME[0]}_$$.out
    cat /tmp/${FUNCNAME[0]}_$$.out | while read _f; do
        local _dist_name="$(echo ${_f//\//_} | sed 's/^\._//')"
        if [[ "${_do_it}" =~ ^[yY] ]]; then
            # May want to use $RANDOM to avoid "Directory not empty" as often directory name is just a version string.
            mv -v ${_f%/} $HOME/.Trash/${_dist_name}
        else
            echo "mv -v ${_f%/} $HOME/.Trash/${_dist_name}"
        fi
    done
}
# synchronising my search.osakos.com
function push2search() {
    # May need to configure .ssh/config to specify the private key
    local _force="$1"
    # 'indexes' and 'cache' are optional
    rsync -vrc -n --exclude 'indexes' --exclude 'cache' --exclude 'tmp' --exclude '.git' --exclude '.idea' search.osakos.com:~/www/search/ $HOME/IdeaProjects/search/
    local _cmd="rsync -vrc --exclude '.git' --exclude '.idea' --exclude '*.md' $HOME/IdeaProjects/search/ search.osakos.com:~/www/search/"
    if [[ "${_force}" =~ ^[yY] ]]; then
        eval "${_cmd}"
        return $?
    fi
    eval "${_cmd} -n"
    echo ""
    read -p "Are you sure?: " "_yes"
    echo ""
    [[ "${_yes}" =~ ^[yY] ]] && eval "${_cmd}"
}

## Work specific functions
if [ -s $HOME/IdeaProjects/samples/runcom/nexus_alias.sh ]; then
    source $HOME/IdeaProjects/samples/runcom/nexus_alias.sh
fi
if [ -s $HOME/IdeaProjects/work/bash/nexus_aliases.sh ]; then
    source $HOME/IdeaProjects/work/bash/nexus_aliases.sh
fi
function pubS() {
    local _backup_server="${1-"dh1"}"
    # If /tmp/pubS.last is older than 1 day, delete it to force checking files
    #find /tmp/pubS.last -mtime +1 -print -delete
    if [ -z "${_backup_server}" ] || ! ssh -q -o ConnectTimeout=3 "${_backup_server}" exit >/dev/null; then
        echo "Can't reach ${_backup_server}. Skipping this server ..." >&2
    else
        echo "# Publishing updated scripts to ${_backup_server} at $(date)" >&2
        [ $HOME/IdeaProjects/work/bash/install_nexus.sh -nt /tmp/pubS.last ] && scp -C $HOME/IdeaProjects/work/bash/install_nexus.sh ${_backup_server}:/var/tmp/share/sonatype/ && cp -v -f $HOME/IdeaProjects/work/bash/install_nexus.sh $HOME/share/sonatype/
        [ $HOME/IdeaProjects/work/bash/install_sonatype.sh -nt /tmp/pubS.last ] && scp -C $HOME/IdeaProjects/work/bash/install_sonatype.sh ${_backup_server}:/var/tmp/share/sonatype/ && cp -v -f $HOME/IdeaProjects/work/bash/install_sonatype.sh $HOME/share/sonatype/
        [ $HOME/IdeaProjects/samples/bash/setup_standalone.sh -nt /tmp/pubS.last ] && scp -C $HOME/IdeaProjects/samples/bash/setup_standalone.sh ${_backup_server}:/usr/local/bin/
        [ $HOME/IdeaProjects/samples/runcom/nexus_alias.sh -nt /tmp/pubS.last ] && scp -C $HOME/IdeaProjects/samples/runcom/nexus_alias.sh ${_backup_server}:/var/tmp/share/sonatype/
        [ $HOME/IdeaProjects/samples/bash/utils.sh -nt /tmp/pubS.last ] && scp -C $HOME/IdeaProjects/samples/bash/utils.sh ${_backup_server}:/var/tmp/share/ && cp -v -f $HOME/IdeaProjects/samples/bash/utils.sh $HOME/share/sonatype/
        [ $HOME/IdeaProjects/samples/bash/utils_db.sh -nt /tmp/pubS.last ] && scp -C $HOME/IdeaProjects/samples/bash/utils_db.sh ${_backup_server}:/var/tmp/share/ && cp -v -f $HOME/IdeaProjects/samples/bash/utils_db.sh $HOME/share/sonatype/
        [ $HOME/IdeaProjects/samples/bash/utils_container.sh -nt /tmp/pubS.last ] && scp -C $HOME/IdeaProjects/samples/bash/utils_container.sh ${_backup_server}:/var/tmp/share/ && cp -v -f $HOME/IdeaProjects/samples/bash/utils_container.sh $HOME/share/sonatype/
        [ $HOME/IdeaProjects/samples/bash/_setup_host.sh -nt /tmp/pubS.last ] && scp -C $HOME/IdeaProjects/samples/bash/_setup_host.sh ${_backup_server}:/var/tmp/share/
        [ $HOME/IdeaProjects/samples/bash/setup_nexus3_repos.sh -nt /tmp/pubS.last ] && scp -C $HOME/IdeaProjects/samples/bash/setup_nexus3_repos.sh ${_backup_server}:/var/tmp/share/sonatype/ && cp -v -f $HOME/IdeaProjects/samples/bash/setup_nexus3_repos.sh $HOME/share/sonatype/ && cp -v -f $HOME/IdeaProjects/samples/bash/setup_nexus3_repos.sh $HOME/IdeaProjects/nexus-toolbox/scripts/
        [ $HOME/IdeaProjects/samples/bash/setup_nexus_iq.sh -nt /tmp/pubS.last ] && scp -C $HOME/IdeaProjects/samples/bash/setup_nexus_iq.sh ${_backup_server}:/var/tmp/share/sonatype/ && cp -v -f $HOME/IdeaProjects/samples/bash/setup_nexus_iq.sh $HOME/share/sonatype/ && cp -v -f $HOME/IdeaProjects/samples/bash/setup_nexus_iq.sh $HOME/IdeaProjects/nexus-toolbox/scripts/
        [ $HOME/IdeaProjects/samples/bash/patch_java.sh -nt /tmp/pubS.last ] && scp -C $HOME/IdeaProjects/samples/bash/patch_java.sh ${_backup_server}:/var/tmp/share/java/
        [ $HOME/IdeaProjects/samples/misc/orient-console.jar -nt /tmp/pubS.last ] && scp $HOME/IdeaProjects/samples/misc/orient-console.jar ${_backup_server}:/var/tmp/share/java/
        [ $HOME/IdeaProjects/samples/misc/h2-console.jar -nt /tmp/pubS.last ] && scp $HOME/IdeaProjects/samples/misc/h2-console.jar ${_backup_server}:/var/tmp/share/java/
        #[ $HOME/IdeaProjects/samples/misc/filelist_Linux_x86_64 -nt /tmp/pubS.last ] && scp $HOME/IdeaProjects/samples/misc/filelist_Linux_x86_64 ${_backup_server}:/var/tmp/share/bin/
        [ $HOME/IdeaProjects/samples/misc/filelistv2_Linux_x86_64 -nt /tmp/pubS.last ] && scp $HOME/IdeaProjects/samples/misc/filelistv2_Linux_x86_64 ${_backup_server}:/var/tmp/share/bin/

        sync_nexus_binaries &>/dev/null &
    fi

    if ! type rsync >/dev/null; then
        echo "rsync command not found. Skipping all remaining part." >&2
        date | tee /tmp/pubS.last
        return 1
    fi

    # If no directories, would like to see errors
    rsync -a $HOME/IdeaProjects/work/bash/log_tests_nxrm.sh $HOME/IdeaProjects/nexus-toolbox/scripts/log_check_scripts/
    rsync -a $HOME/IdeaProjects/samples/bash/monitoring/*.sh $HOME/IdeaProjects/nexus-monitoring/scripts/
    #cp -v -f $HOME/IdeaProjects/work/nexus-groovy/src2/TrustStoreConverter.groovy $HOME/IdeaProjects/nexus-toolbox/scripts/
    rsync -a $HOME/IdeaProjects/samples/java/asset-dupe-checker/src/main/java/AssetDupeCheckV2.java $HOME/IdeaProjects/nexus-toolbox/asset-dupe-checker/src/main/java/ && rsync -a $HOME/IdeaProjects/samples/misc/asset-dupe-checker-v2.jar $HOME/IdeaProjects/nexus-toolbox/asset-dupe-checker/

    if [ -d "$HOME/IdeaProjects/nexus-toolbox/blob-lister/FileListV2" ]; then
        rsync -av $HOME/IdeaProjects/samples/golang/FileListV2/ $HOME/IdeaProjects/nexus-toolbox/blob-lister/FileListV2/
    fi

    if [ -d "$HOME/IdeaProjects/nexus-monitoring/resources" ]; then
        rsync -av $HOME/IdeaProjects/samples/misc/*-console*.jar $HOME/IdeaProjects/nexus-monitoring/resources/
        rsync -av $HOME/IdeaProjects/samples/misc/filelist_* $HOME/IdeaProjects/nexus-monitoring/resources/
        rsync -av $HOME/IdeaProjects/samples/misc/filelistv2_* $HOME/IdeaProjects/nexus-monitoring/resources/
        cd  $HOME/IdeaProjects/samples/golang/FileListV2/ && \
            tar -czvf ./filelistv2.src.tar.gz $(find . -type f -name '*.go' -not -name '*_test.go') && \
            mv -v ./filelistv2.src.tar.gz $HOME/IdeaProjects/nexus-monitoring/resources/
        cd -
    fi

    date | tee /tmp/pubS.last
}
function sync_nexus_binaries() {
    local _host="${1:-"dh1"}"
    echo "Synchronising IQ binaries from/to ${_host} ..." >&2
    rsync --contimeout=3 -Prc ${_host}:/var/tmp/share/sonatype/nexus-iq-server-*-bundle.tar.gz $HOME/.nexus_executable_cache/ || return $?
    rsync -Prc $HOME/.nexus_executable_cache/nexus-iq-server-*-bundle.tar.gz ${_host}:/var/tmp/share/sonatype/
    rsync -Prc $HOME/.nexus_executable_cache/nexus-iq-cli-*.jar ${_host}:/var/tmp/share/sonatype/
}

function sync_mac() {
    local _host="${1:-"${REMOTE_MAC}"}"
    local _sync_misc_configs="${2}"
    if [ -z "${_host}" ]; then
        echo "ERROR: Remote host is not specified. Please provide a remote host or set REMOTE_MAC environment variable." >&2
        return 1
    fi
    syncGitReposWithRemotePC "${_host}" "$USER" "IdeaProjects/samples" "$HOME" #|| return $?
    syncGitReposWithRemotePC "${_host}" "$USER" "IdeaProjects/work" "$HOME"    #|| return $?

    [ "${_host}" != "${REMOTE_MAC}" ] && return 0 # Only syncing ${REMOTE_MAC} for below

    echo "# Syncing ~/.codex/config.toml, ~/.agents/skills and ~/.claude/skills to ${_host} ..." >&2
    rsync -b --suffix=.$(date +%Y%m%d).bak $HOME/.codex/config.toml ${_host}:~/.codex/
    #rsync -b --suffix=.$(date +%Y%m%d).bak $HOME/.claude/settings.json ${_host}:~/.claude/
    rsync -avz --delete $HOME/.agents/skills/ ${_host}:~/.agents/skills/
    rsync -avz --delete $HOME/.claude/skills/ ${_host}:~/.claude/skills/
    rsync -avz --delete \
                --exclude='auth.json' \
                --exclude='sessions/' \
                --exclude='cache/' \
                 $HOME/.pi/agent/ ${_host}:~/.pi/agent/

    echo "# Syncing ~/Documents/sonatype to ${_host} ..." >&2
    rsync -avz $HOME/Documents/sonatype/ ${_host}:~/Documents/sonatype/

    if [ "${_sync_misc_configs}" == "Y" ]; then
        # If there is something do not want to sync frequently.
        echo "# WARN: Syncing important configs to ${_host} ... (wait for 3 seconds) ..." >&2; sleep 3

        #echo "# Syncing .bashrc and .netrc to ${_host} ..." >&2
        # Always local wins (using rsync as scp doesn't have backup option)
        rsync -b --suffix=.$(date +%Y%m%d).bak $HOME/.bashrc ${_host}:~/
        rsync -b --suffix=.$(date +%Y%m%d).bak $HOME/.netrc ${_host}:~/

        echo "# Syncing .ssh to ${_host} ... " >&2
        # If remote has newer, do not replace (TODO: but should warn)
        rsync -avzi -u $HOME/.ssh/ ${_host}:$HOME/.ssh/
    fi

    # Pulling oMlx configs from _host
    echo "# Pulling oMlx configs from ${_host} ..." >&2
    scp -C ${_host}:~/.omlx/model_settings.json $HOME/IdeaProjects/samples/runcom/omlx_model_settings.json
    if scp -C ${_host}:~/.omlx/settings.json $HOME/IdeaProjects/samples/runcom/omlx_settings.json; then
        # remove "auth" entries from the settings.json file
        jq 'del(.auth)' $HOME/IdeaProjects/samples/runcom/omlx_settings.json > $HOME/IdeaProjects/samples/runcom/omlx_settings.json.tmp && mv -v -f $HOME/IdeaProjects/samples/runcom/omlx_settings.json.tmp $HOME/IdeaProjects/samples/runcom/omlx_settings.json
    fi
}

function set_classpath() {
    local _port_or_dir="${1}"
    if [[ "${_port_or_dir}" =~ ^[0-9]+$ ]]; then
        local _p=$(lsof -ti:${_port} -s TCP:LISTEN) || return $?
        # requires jcmd in the path
        export CLASSPATH=".:$(jcmd ${_p} VM.system_properties | sed -E -n 's/^java.class.path=(.+$)/\1/p' | sed 's/[\]:/:/g')"
    elif [ -d "${_port_or_dir}" ]; then
        local _tmp_cp="$(find ${_port_or_dir%/} -type f -name '*.jar' | tr '\n' ':')"
        export CLASSPATH=".:${_tmp_cp%:}"
    fi
}

#update_cacerts_from_host "nxrm3helmha-k8s.standalone.localdomain:443" $JAVA_HOME_21/zulu-21.jdk/Contents/Home/lib/security/cacerts
function update_cacerts_from_host() {
    local _host_port="$1" # local.standalone.localdomain:8479
    local _truststore="$2"
    local _alias="$3"
    if [ -z "${_host_port}" ]; then
        echo "Usage: ${FUNCNAME[0]} <host:port> [truststore_path] [alias_name]" >&2
        return 1
    fi
    if [ -z "${_truststore}" ]; then
        if [ -z "${JAVA_HOME}" ]; then
            echo "Either truststore_path or JAVA_HOME environment variable must be set." >&2
            return 2
        fi
        _truststore="$(find ${JAVA_HOME%/} -maxdepth 4 -name cacerts | head -n1)"
    fi
    if [ ! -f "${_truststore}" ]; then
        echo "Truststore file ${_truststore} not found." >&2
        return 3
    fi
    if [ -z "${_alias}" ]; then
        _alias="$(echo ${_host_port} | sed -E 's/[:\/]/_/g')"
    fi
    # -J-Dhttps.proxyHost={PROXY_HOSTNAME} -J-Dhttps.proxyPort={PROXY_PORT}
    keytool -printcert -rfc -sslserver ${_host_port} > /tmp/server.pem || return $?
    tac /tmp/server.pem | sed '/-----BEGIN CERTIFICATE-----/q' | tac > /tmp/server_last.pem || return $?
    if [ -s /tmp/server_last.pem ]; then
        echo "# Retrieved certificate from ${_host_port}" >&2
    else
        echo "# Failed to retrieve certificate from ${_host_port}" >&2
        return 1
    fi
    update_cacerts "/tmp/server_last.pem" "${_alias}" "${_truststore}"
}
function update_cacerts() {
    local _pem="$1"
    local _alias="$2"
    local _truststore="${3}"
    [ ! -f "${_pem}" ] && return 11
    [ -z "${JAVA_HOME}" ] && return 12
    if [ -z "${_truststore}" ]; then
        if [ -f "${JAVA_HOME%/}/jre/lib/security/cacerts" ]; then
            _truststore="${JAVA_HOME%/}/jre/lib/security/cacerts"
        elif [ -f "${JAVA_HOME%/}/lib/security/cacerts" ]; then
            _truststore="${JAVA_HOME%/}/lib/security/cacerts"
        else
            _truststore="$(find ${JAVA_HOME%/} -maxdepth 4 -name cacerts | head -n1)"
            [ -z "${_truststore}" ] && return 13
        fi
    fi
    [ -z "${_alias}" ] && _alias="$(basename "${_pem%%.*}")"
    echo 'keytool -importcert -trustcacerts -alias "'${_alias}'" -keystore "'${_truststore}'" -file "'${_pem}'" -noprompt -storepass changeit' >&2
    keytool -importcert -trustcacerts -alias "${_alias}" -keystore "${_truststore}" -file "${_pem}" -noprompt -storepass changeit
}

function oApi() {
    # https://ollama.readthedocs.io/en/api/
    local _query="${1}"
    local _model="${2:-"mistral"}"
    local _keep_alive="${3:-"5m"}"
    if [ -z "${_query}" ]; then
        echo "Usage: ${FUNCNAME[0]} <query> [model]" >&2
        return 1
    fi
    # '//\"/\\\"' is a doggy way to escape double quotes in the query,
    # and ... seems it's necessary to store it in a variable, somehow.
    local _q="${_query//\"/\\\"}"
    cat << EOF > /tmp/${FUNCNAME[0]}_query_$$.json
{
  "model": "${_model}",
  "prompt": "${_q}",
  "keep_alive": "${_keep_alive}",
  "stream": false
}
EOF
    curl -sSf -o "/tmp/${FUNCNAME[0]}_result_$$.json" -L "http://localhost:11434/api/generate" -H "Content-Type: application/json" -d@"/tmp/${FUNCNAME[0]}_query_$$.json" || return $?
    if [ -s /tmp/${FUNCNAME[0]}_result_$$.json ]; then
        cat /tmp/${FUNCNAME[0]}_result_$$.json | JSON_SEARCH_KEY="response" sortjson
        echo "# Result: /tmp/${FUNCNAME[0]}_result_$$.json" >&2
    else
        echo "# No results found" >&2
        return 1
    fi
}

alias mount_samsung='open "smb://${REMOTE_MAC}/Samsung_T5"'
function startCommonUtils() {
    local __doc__="Not prefer to add many services, so this function is for starting common services"
    local _remote_host="${1:-"${REMOTE_MAC}"}"
    local _start_extra="${2:-"n"}"
    local _with_localai="${3:-"y"}"
    local _with_mlx="${4:-"n"}"
    local _with_ollama="${5:-"n"}"

    # If /Volumes/Samsung_T5 is not mounted, then mount it (using password from keychain)
    #if [ -n "${_remote_host}" ] && [ ! -d "/Volumes/Samsung_T5" ]; then
    # Currently testing NFS mount
    #    echo "# Mounting /Volumes/Samsung_T5 from ${_remote_host}" >&2
    #    timeout 10 open "smb://${_remote_host}/Samsung_T5"
    #fi
    # If _remote_host is specified and /Volumes/Samsung_T5 is not mounted as NFS, then mount it using NFS
    if [ -n "${_remote_host}" ] && ! mount | grep -qE '^/dev/disk.+/Volumes/Samsung_T5' && ! mount | grep -q 'nfsmounts/Samsung_T5'; then
        #echo "# Restarting nfsd on ${REMOTE_MAC} and showing exports ..." >&2
        #timeout 30 ssh -t ${REMOTE_MAC} "sudo nfsd restart && sleep 3 && showmount -e"
        echo "# Mounting ~/nfsmounts/Samsung_T5 from ${_remote_host} ..." >&2
        # Using NFS is because some command line tool such as codex doesn't work with SMB without extra privileges.
        timeout 60 sudo mount -t nfs -o locallocks ${_remote_host}:/Volumes/Samsung_T5 $HOME/nfsmounts/Samsung_T5
        if [ $? -ne 0 ]; then
            echo "# ERROR: Failed to mount ~/nfsmounts/Samsung_T5 from ${_remote_host}" >&2
            echo " Use: ssh -t ${_remote_host} \"sudo nfsd restart && sleep 3 && showmount -e\""; sleep 3
            # When /etc/exports is modified, sudo nfsd checkexports
        fi
    fi
    # Check if $HOME/Documents/cases is a broken symlink.
    if [ -L "$HOME/Documents/cases" ] && [ ! -e "$HOME/Documents/cases" ]; then
        echo "# ERROR: $HOME/Documents/cases is a broken symlink. Please fix it." >&2
        ls -l "$HOME/Documents/cases"
        return 1
    fi

    #### Starting services
    if type pgStatus &>/dev/null; then
        echo "# Starting PostgreSQL service ..." >&2
        pgStatus start
    else
        echo "# WARN: pgStatus command not found. Skipping PostgreSQL service start." >&2
    fi

    if type ttyd &>/dev/null && [ -s "$HOME/IdeaProjects/work/bash/ttyd-entry.sh" ]; then
        # If ttyd is not running on port 7681, then start it
        if lsof -i:7681 -s TCP:LISTEN | grep -q '^ttyd'; then
            echo "# Port 7681 is used by ttyd" >&2
        else
            local _pid="$(lsof -ti:7681 -s TCP:LISTEN)"
            echo "# Port 7681 is used by PID ${_pid}. Killing this PID to restart ttyd ... ..." >&2
            sleep 3
            kill ${_pid}
            sleep 3
            # Check if the process is still running and kill it forcefully if needed
            if ps -p ${_pid} > /dev/null 2>&1; then
                echo "# PID ${_pid} is still running. Killing it forcefully ..... .." >&2
                sleep 5
                kill -9 ${_pid}
                sleep 2
            fi
        fi
        echo "# Starting ttyd on port 7681 with $HOME/IdeaProjects/work/bash/ttyd-entry.sh ." >&2
        ttyd -i lo0 -p 7681 -W -a $HOME/IdeaProjects/work/bash/ttyd-entry.sh &>/tmp/ttyd.log &
        sleep 1
        tail /tmp/ttyd.log
    else
        echo "# WARN: ttyd command not found or $HOME/IdeaProjects/work/bash/ttyd-entry.sh is missing. Skipping ttyd service start." >&2
    fi

    if [[ "${_start_extra}" =~ ^[yY] ]]; then
        echo "# Starting extra services (currently slackS) ..." >&2
        #tabby_start
        slackS
        #chrome-work
        #open -na "Google Chrome"
    fi

    # This part is not specific to local AI
    #source $HOME/.pyvenv_new/bin/activate || return $?
    #if [ -s "$HOME/.mcps.json" ]; then
    #    # This is for Open WebUI as it doesn't support stdio for MCP
    #    echo "# Starting mcpo (127.0.0.1:48000) with config $HOME/.mcps.json" >&2
    #    #pip install mcpo
    #    mcpo --host 127.0.0.1 --port 48000 --config $HOME/.mcps.json &>/tmp/mcpo.log &
    #    sleep 1
    #    tail /tmp/mcpo.log
    #fi

    ### Synching files with reomote and cloud
    if type sync_mac &>/dev/null; then
        echo "# Starting sync_mac" >&2
        sync_mac &>/tmp/sync_mac.log &
        sleep 1
        tail /tmp/sync_mac.log
    fi

    local _sage_docs_sync_pid=""
    export DEST_DIR="$HOME/Documents/sonatype/pdf_latest_docs"
    if [ -s $HOME/IdeaProjects/work/bash/sage_docs_sync.sh ]; then
        echo "# Starting sage_docs_sync.sh in background ..." >&2; sleep 2
        bash $HOME/IdeaProjects/work/bash/sage_docs_sync.sh &>/tmp/sage_docs_sync.log &
        _sage_docs_sync_pid=$!
        sleep 1
    fi

    local _should_update_zg="n"
    if type gDrivePull &>/dev/null; then
        echo "# Starting gDrivePull" >&2
        local gd_backup_dir="$HOME/Documents/sonatype"
        if gDrivePull "$gd_backup_dir"; then
            echo "# gDrivePull completed successfully." >&2
            _should_update_zg="y"
        else
            echo "# ERROR: gDrivePull failed. Skipping zg indexing." >&2
        fi
    fi

    if [ -n "${_sage_docs_sync_pid}" ]; then
        if ps -p "${_sage_docs_sync_pid}" > /dev/null 2>&1; then
            echo "# sage_docs_sync.sh is still running with PID ${_sage_docs_sync_pid}. Waiting for it to complete..." >&2
            wait "${_sage_docs_sync_pid}"
        fi
        echo "# sage_docs_sync.sh has already completed." >&2
        tail /tmp/sage_docs_sync.log

        if type pdf2md &>/dev/null; then
            find ${DEST_DIR%/} -type f -name '*.pdf' -newer ${DEST_DIR%/}/.last_sync_start | while read -r _pdf; do
                echo "# Converting ${_pdf} to Markdown..." >&2
                pdf2md "${_pdf}" "" "Y" || echo "WARN: Failed to convert ${_pdf} to Markdown." >&2
            done
        else
            echo "WARN: pdf2md not found. Skipping PDF to Markdown conversion." >&2
        fi
    fi

    ### Local AI related services
    if [[ "${_with_localai}" =~ ^[yY] ]]; then
        if type /opt/homebrew/bin/zg &>/dev/null && ! /opt/homebrew/bin/zg --server status | grep -q -w -i 'ready'; then
            echo "# Starting zvac-grep MCP on $(hostname) ..." >&2; sleep 2
            /opt/homebrew/bin/zg --server on
        fi

        #if type apfel &>/dev/null; then
            # Check afel is running on port 11435, if not, start it
        #    local _listening_pid="$(lsof -ti:11435 -s TCP:LISTEN)"
        #    if [ -n "${_listening_pid}" ]; then
        #        echo "# PID: ${_listening_pid} is running on port 11435" >&2
        #    else
        #        echo "# Starting apfel on port 11435" >&2
        #        apfel --serve --port 11435 &>/tmp/apfel.out &
        #        sleep 1
        #        tail /tmp/apfel.out
        #    fi
        #fi

        #if type uvx &>/dev/null; then
        #    echo "# Starting open-terminal (127.0.0.1:48001)" >&2
        #    uvx open-terminal run --host 127.0.0.1 --port 48001 --cwd $HOME/Documents/cases --api-key admin123 &>/tmp/uvx_open-terminal.log &
        #    sleep 1
        #    tail /tmp/uvx_open-terminal.log
        #fi

        if [[ "${_with_mlx}" =~ ^[yY] ]] && type vllm-mlx &>/dev/null; then
            local _listening_pid="$(lsof -ti:48080 -s TCP:LISTEN)"
            if [ -n "${_listening_pid}" ]; then
                echo "# PID: ${_listening_pid} is running on port 48080" >&2
            else
                # NOTE: Currently vllm-mlx does not work with CodeX app, but as this function is for Open WebUI, starting.
                #       Not checking ' && type $HOME/.pyvenv_new/bin/vllm-mlx &>/dev/null' as it should fail with error
                #       Using https://huggingface.co/mlx-community/gemma-4-12B-it-qat-4bit
                vllm-mlx serve mlx-community/gemma-4-12B-it-qat-4bit \
                    --enable-auto-tool-choice \
                    --tool-call-parser gemma4 \
                    --reasoning-parser gemma4 \
                    --port 48080 &>/tmp/vllm-mlx.log &
                #vllm-mlx serve mlx-community/gemma-4-e4b-it-8bit --port 48080 &>/tmp/vllm-mlx.log &
                sleep 1
                tail /tmp/vllm-mlx.log
            fi
        elif [[ "${_with_ollama}" =~ ^[yY] ]] && type ollama &>/dev/null; then
            local _listening_pid="$(lsof -ti:11434 -s TCP:LISTEN)"
            if [ -n "${_listening_pid}" ]; then
                echo "# PID: ${_listening_pid} is running on port 11434" >&2
            else
                OLLAMA_NO_CLOUD="1" OLLAMA_FLASH_ATTENTION="1" OLLAMA_KV_CACHE_TYPE="q8_0" OLLAMA_NUM_PARALLEL="2" ollama serve &>/tmp/ollama.log &
                sleep 3
                tail $HOME/.ollama/logs/server.log
                ollama list
                echo "# how to stop 'killall Ollama && pkill ollama'" >&2
            fi
        #elif type mirai &>/dev/null; then
        #    # Using port 7990 as zg uses 7999 on my Mac
        #    if ! curl -sf -m5 -o/dev/null http://127.0.0.1:7990/v1/models; then
        #        echo "# Starting mirai uzu with 'trymirai/Qwen3.5-9B-M' on 127.0.0.1:7990 ..." >&2; sleep 2
        #        /opt/homebrew/bin/mirai server --model trymirai/Qwen3.5-9B-M --port 7990 &> /tmp/mirai_uzu.log &
        #        sleep 2
        #        tail -n 20 /tmp/mirai_uzu.log
        #    fi
        fi

        # NOTE: If pandasai or jupyterlab-ai, no webUI required
        #       Also, not starting this because I'm using Open WebUI app
        #if  [ -s "$HOME/.pyvenv_new/bin/open-webui" ]; then
        #    open-webui serve --host 127.0.0.1 --port 48080 &>/tmp/open-webui.log &
        #fi

        if [[ "${_should_update_zg}" =~ ^[yY] ]] && [ -d "${gd_backup_dir}" ]; then
            updateLocalIndex "${gd_backup_dir}" || echo "# WARN: updateLocalIndex failed." >&2
        fi
    fi

    # Delete /tmp/update_commands.last if older than 1 day, so that next time it will update commands
    find /tmp -name 'update_commands*.last' -mtime +1 -delete
    if [ ! -f /tmp/update_commands_codex.last ]; then
        echo "# Updating frequently updated commands ..." >&2
        if type codex &>/dev/null; then
            echo "# Updating codex commands ..." >&2
            codex update && touch /tmp/update_commands_codex.last
        fi
    fi
    if [ ! -f /tmp/update_commands_claude.last ]; then
        if type claude &>/dev/null; then
            echo "# Updating claude commands ..." >&2
            claude update && touch /tmp/update_commands_claude.last
        fi
    fi
    if [ ! -f /tmp/update_commands_pi.last ]; then
        if type pi &>/dev/null; then
            echo "# Updating pi commands ..." >&2
            pi update && touch /tmp/update_commands_pi.last
            pi update --extensions #&& touch /tmp/update_commands_pi.last
        fi
    fi

    if [ -s "$HOME/IdeaProjects/samples/python/ai_agent_daily_usage.py" ]; then
        echo "#--------------------------------" >&2
        echo "# Running ai_agent_daily_usage.py for yesterday ..." >&2
        python3 "$HOME/IdeaProjects/samples/python/ai_agent_daily_usage.py" --yesterday
        echo "#--------------------------------" >&2
        echo "" >&2
    fi

    echo "#--------------------------------" >&2
    echo "# Deleting misc logs ..." >&2
    # TODO: Daily log cleanup
    # Delete older than 1 day files from $HOME/iTerm2 and $HOME/.pi/agent/extensions/pi-permission-system/logs
    find $HOME/iTerm2 -type f -mtime +1 -delete
    du -sh $HOME/iTerm2
    find $HOME/.pi/agent/extensions/pi-permission-system/logs -type f -mtime +1 -delete
    du -sh $HOME/.pi/agent/extensions/pi-permission-system/logs
    find $HOME/.codex/sessions -type f -mtime +45 -delete
    find $HOME/.codex/sessions -mindepth 1 -type d -empty -delete
    du -sh $HOME/.codex/sessions
    find $HOME/.claude/projects -type f -mtime +45 -delete
    find $HOME/.claude/projects -mindepth 1 -type d -empty -delete
    du -sh $HOME/.claude/projects
    echo "#--------------------------------" >&2
}