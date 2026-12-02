#!/usr/bin/env bash
# BASH script to setup Nexus IQ configs
#   bash <(curl -sSfL https://raw.githubusercontent.com/hajimeo/samples/master/bash/setup_nexus_iq.sh --compressed) -A
#
# For local test:
#   _import() { source /var/tmp/share/sonatype/$1; } && export -f _import
#
# How to source:
#   source /dev/stdin <<< "$(curl -sSfL https://raw.githubusercontent.com/hajimeo/samples/master/bash/setup_nexus_iq.sh --compressed)"
#   #export _IQ_URL="http://localhost:8070/"
#   _AUTO=true main
#
# TODO: some of functions uses python, which does not exist in the image
# TODO: Direct / Transitive example for Java and NPM
#
_DL_URL="${_DL_URL:-"https://raw.githubusercontent.com/hajimeo/samples/master"}"
type _import &>/dev/null || _import() {
    [ ! -s /tmp/${1} ] && curl -sf --compressed "${_DL_URL%/}/bash/$1" -o /tmp/${1}
    . /tmp/${1}
}

_import "utils.sh"
_import "utils_db.sh"

function usage() {
    local _filename="$(basename $BASH_SOURCE)"
    echo "Main purpose of this script is to create repositories with some sample components.
Also functions in this script can be used for testing downloads and uploads.

#export _IQ_URL='http://SOME_REMOTE_IQ:8070/'
./${_filename} -A

DOWNLOADS:
    curl ${_DL_URL%/}/bash/${_filename} -o ${_WORK_DIR%/}/sonatype/${_filename}

REQUIREMENTS / DEPENDENCIES:
    If Mac, 'gsed' and 'ggrep' are required (brew install gnu-sed grep)
    Also, currently requires 'python'

COMMAND OPTIONS:
    -A
        Automatically setup repositories against _IQ_URL Nexus (best effort)
    -r <response_file_path>
        Specify your saved response file. Without -A, you can review your responses.
    -f <format1,format2,...>
        Comma separated repository formats.
        Default: ${_REPO_FORMATS}
    -v <nexus version>
        Install Nexus with this version number (eg: 1.170.0)
    -d <dbname>
        Existing PostgreSQL DB name or 'h2'

    -h list
        List all functions
    -h <function name>
        Show help of the function

EXAMPLE COMMANDS:
Start script with interview mode:
    sudo ${_filename}

Using default values and NO interviews:
    sudo ${_filename} -A

Create IQ 1.170.0 and setup available formats:
    sudo ${_filename} -v 1.170.0 [-A]

Using previously saved response file and review your answers:
    sudo ${_filename} -r ./my_saved_YYYYMMDDhhmmss.resp

Using previously saved response file and NO interviews:
    sudo ${_filename} -A -r ./my_saved_YYYYMMDDhhmmss.resp
"
}

## Global variables
: ${_DOMAIN:="standalone.localdomain"}
: ${_ADMIN_USER:="admin"}
: ${_ADMIN_PWD:="admin123"}
: ${_IQ_URL:="http://localhost:8070/"}
: ${_IQ_TEST_URLS:="http://localhost:8070/ http://${REMOTE_MAC:-"localhost"}:8070/ http://utm-ubuntu:8070/ https://nxiqha-k8s.${_DOMAIN#.}/"}
: ${_CLM_STAGING:=""}
_TMP="/tmp" # for downloading/uploading assets
_DEBUG=false

# To upgrade (from ${_dirname}/):
#mv -f -v ./config.yml{,.tmp} && tar -xvf $HOME/.nexus_executable_cache/nexus-iq-server-1.195.0-01-bundle.tar.gz && cp -p -v ./config.yml{.tmp,}
function f_install_iq() {
    local __doc__="Install specific IQ version (to recreate sonatype-work and DB, _RECREATE_ALL=Y)"
    local _ver="${1:-"latest"}"
    local _dbname="${2}"
    local _dbusr="${3:-"nexus"}" # Specifying default as do not want to create many users/roles
    local _dbpwd="${4:-"${_dbusr}123"}"
    local _port="${5:-"${_IQ_INSTALL_PORT}"}" # If not specified, checking from 8070
    local _dirpath="${6}"                     # If not specified, create a new dir under current dir
    local _download_dir="${7}"
    local _starting="${_NEXUS_START}"
    if [ -z "${_port}" ]; then
        _port="$(_find_port "8070" "" "^8071$")"
        [ -z "${_port}" ] && return 1
        if [ ${_port} -ne 8070 ]; then
            _log "WARN" "Using port: *** ${_port} ***"
            sleep 1
        fi
    fi
    if [ -n "${_dbname}" ]; then
        if [[ "${_dbname}" =~ _ ]]; then
            _log "WARN" "PostgreSQL allows '_' but not this function, so removing"
            _dbname="$(echo "${_dbname}" | tr -d '_')"
        fi
        # I think PostgreSQL doesn't work with mixed case.
        _dbname="$(echo "${_dbname}" | tr '[:upper:]' '[:lower:]')"
    fi
    if [ -z "${_dirpath}" ]; then
        _dirpath="./nxiq_${_ver}"
        [ -n "${_dbname}" ] && _dirpath="${_dirpath}_${_dbname}"
        [ "${_port}" != "8070" ] && _dirpath="${_dirpath}_${_port}"
    fi
    if [[ "${_RECREATE_ALL-"Y"}" =~ [yY] ]]; then
        if [ -d "${_dirpath%/}" ]; then
            _log "WARN" "Removing ${_dirpath%/} (to avoid set _RECREATE_ALL='N')"
            sleep 3
            rm -v -rf "${_dirpath%/}" || return $?
        fi
        _RECREATE_DB="Y"
    fi

    local _jar_file="$(_download_installer "${_ver}" "${_dirpath}" "${_download_dir}")" || return $?
    [ -z "${_jar_file}" ] && return 11
    local _cfg_file="./config.yml"
    [ ! -s "${_cfg_file}" ] && _cfg_file="$(find ${_dirpath%/} -maxdepth 3 -type f -name 'config.yml' 2>/dev/null | sort -V | tail -n1)"
    [ -z "${_cfg_file}" ] && return 12

    if [ ! -f "${_cfg_file}.orig" ]; then
        cp -p "${_cfg_file}" "${_cfg_file}.orig"
    fi
    # TODO: From v138, most of configs need to use API: https://help.sonatype.com/iqserver/automating/rest-apis/configuration-rest-api---v2
    if [[ "${_CLM_STAGING}" =~ ^[yY] ]]; then
        grep -qE '^hdsUrl:' "${_cfg_file}" || echo -e "hdsUrl: https://clm-staging.sonatype.com/\n$(cat "${_cfg_file}")" >"${_cfg_file}"
    fi
    local _license_path="$(_export_license_path)"
    if [ ! -s "${_license_path}" ]; then
        _log "ERROR" "_LICENSE_PATH is not set or empty."
        return 1
    fi
    [ ! -s "${_license_path}" ] && _log "WARN" "No license file found. Please set _LICENSE_PATH to your license file."
    grep -qE '^licenseFile' "${_cfg_file}" || echo -e "licenseFile: ${_license_path%/}\n$(cat "${_cfg_file}")" >"${_cfg_file}"
    grep -qE '^\s*port: 8070' "${_cfg_file}" && sed -i.tmp 's/port: 8070/port: '${_port}'/g' "${_cfg_file}"
    grep -qE '^\s*port: 8071' "${_cfg_file}" && sed -i.tmp 's/port: 8071/port: '$((${_port} + 1))'/g' "${_cfg_file}"
    rm -f "${_cfg_file}.tmp"

    if [ -n "${_dbname}" ]; then
        # NOTE: currently assuming "database:" is the end of file
        _update_db_config "${_cfg_file}" "${_dbname}" "${_dbusr}" "${_dbpwd}" "5432" "${_dirpath%/}" || return $?
        _log "INFO" "Creating database with \"${_dbusr}\" \"********\" \"${_dbname}\" in localhost:5432"
        if ! _RECREATE_DB=${_RECREATE_DB} _postgresql_create_dbuser "${_dbusr}" "${_dbpwd}" "${_dbname}"; then
            _log "WARN" "Failed to create ${_dbusr} or ${_dbname}"
        fi
    fi

    [ ! -d "${_dirpath%/}/log" ] && mkdir -v -m 777 "${_dirpath%/}/log"
    if _isYes "${_starting}"; then
        echo "Starting with: java -jar ${_jar_file} server ${_cfg_file} >${_dirpath%/}/log/iq-server.out 2>${_dirpath%/}/log/iq-server.err &"
        sleep 3
        eval "java -jar ${_jar_file} server ${_cfg_file} >./log/iq-server.out 2>./log/iq-server.err &"
    else
        cd "${_dirpath%/}" || return $?
        echo "To start: java -jar ${_jar_file} server ${_cfg_file} 2>./log/iq-server.err"
        if type iqStart &>/dev/null; then
            if type f_config_update &>/dev/null; then
                echo "      Or: iqStart & f_config_update; fg"
            else
                echo "      Or: iqStart"
            fi
        fi
    fi
}

function f_uninstall_iq() {
    local __doc__="Uninstall IQ by deleting database and directory"
    local _dirpath="${1}"
    if [ ! -d "${_dirpath%/}" ] || [[ ! "${_dirpath}" =~ [/]*nxiq_ ]]; then
        echo "Incorrect _dirpath"
        return 1
    fi
    local _config_yml="$(find ${_dirpath%/} -mindepth 1 -maxdepth 5 -name 'config.yml' 2>/dev/null | sort -V | head -n1)"
    if [ ! -s "${_config_yml}" ]; then
        echo "config.yml not found or empty"
        return 1
    fi
    echo "Uninstalling IQ in ${_dirpath%/} with config.yml: ${_config_yml} ..."
    _export_postgres_config "${_config_yml}" || return $?
    if [ -z "${_DBNAME}" ]; then
        echo "Database name is not set in ${_config_yml}"
        return 1
    fi
    local _pcmd="psql -h ${_DBHOST} -p ${_DBPORT:-"5432"} -U ${_DBUSER} -d template1 -c \"DROP DATABASE ${_DBNAME}\""
    echo "${_pcmd}"; sleep 3
    eval "${_pcmd}" || return $?
    rm -rf -v "${_dirpath%/}"
}

function f_upgrade_this_iq() {
    local __doc__="Upgrade this IQ version ('this' means starting this function from the extracted nexus-iq-server-<version> dir)"
    local _ver="${1}" # 'latest'
    local _download_dir="${2}"

    _download_installer "${_ver}" "." "${_download_dir}" "Y" || return $?
}

function _download_installer() {
    local _ver="${1}" # If 'latest', _filename=latest.tgz
    local _dirpath="${2}" # If not specified, create a new dir under current dir
    local _download_dir="${3}"
    local _force_extract="${4}"

    local _tgz_ver="${_ver}"
    [[ "${_ver}" =~ ^1\.[0-9]+\.[0-9]+$ ]] && _tgz_ver="${_ver}-*"
    local _filename="nexus-iq-server-${_tgz_ver}-bundle.tar.gz"
    # NOTE: from v205, now the final url includes architecture.
    if [[ "${_ver}" =~ ^1\.(20[5-9]|2[1-9]) ]]; then
        # Currently only `linux` no `darwin` tgz, and as this script is for Bash, using `linux`.
        #https://download.sonatype.com/clm/server/nexus-iq-server-1.205.0-03-linux-x86_64.tgz
        #https://download.sonatype.com/clm/server/nexus-iq-server-1.205.0-03-linux-aarch_64.tgz
        local _arch="$(uname -m)"
        if [ "${_arch}" == "arm64" ] || [ "${_arch}" == "aarch64" ]; then
            _arch="aarch_64"    #why dash ...
        fi
        _filename="nexus-iq-server-${_tgz_ver}-linux-${_arch}.tgz"
    elif [ -z "${_ver}" ] || [ "${_ver}" == "latest" ]; then
        _log "WARN" "Downloading latest.tgz from https://download.sonatype.com/clm/server/latest.tgz which can't specify the architecture"
        _filename="latest.tgz"
        if [ -z "${_download_dir}" ]; then
            _download_dir="${_TMP%/}/nxiq_latest_$$"
        fi
        # If the file already exists and newer than 1 days, reuse it. Otherwise, deleting it will re-download the latest.tgz
        if [ -s "${_download_dir%/}/${_filename}" ] && [ -n "$(find "${_download_dir%/}/${_filename}" -mtime -1)" ]; then
            _log "INFO" "Using ${_download_dir%/}/${_filename} as it is newer than 1 day"
        else
            if [ -d "${_download_dir%/}" ]; then
                rm -v -f "${_download_dir%/}/*"
            fi
        fi
    fi

    if [ -n "${_download_dir}" ] && [ ! -d "${_download_dir%/}" ]; then
        mkdir -v -p "${_download_dir%/}" || return $?
    fi

    # This function export _LICENSE_PATH
    _log "INFO" "Downloading ${_filename} to ${_download_dir%/} ..."
    _prepare_install "${_dirpath}" "https://download.sonatype.com/clm/server/${_filename}" "${_download_dir}" "${_force_extract}" || return $?

    if [ -d "${HOME%/}/.nexus_executable_cache" ]; then
        local _dist_filename="$(basename "${_filename}")"
        if [ "${_filename}" == "latest.tgz" ]; then
            local _new_filename_base="$(basename "$(find ${_dirpath%/} -maxdepth 1 -type d -name "nexus-iq-server-*" 2>/dev/null | sort -V | tail -n1)")"
            if [ -z "${_new_filename_base}" ]; then
                _log "WARN" "Failed to find nexus-iq-server-* dir under ${_dirpath%/}"
                _dist_filename=""
            else
                _dist_filename="${_new_filename_base}.tgz"
            fi
        fi
        cp -v -p "${_download_dir%/}/${_filename}" "${HOME%/}/.nexus_executable_cache/${_dist_filename}"
    fi

    # NOT good way but most of the time works.
    local _jar_file="$(find ${_dirpath%/} -maxdepth 3 -type f -name "insight-brain-service-*.jar" 2>/dev/null | sort -V | tail -n1)"
    if [ -z "${_jar_file}" ]; then
        # Older than v205
        _jar_file="$(find ${_dirpath%/} -maxdepth 3 -type f -name "nexus-iq-server-*.jar" 2>/dev/null | sort -V | tail -n1)"
    fi
    echo "${_jar_file}"
}

### Database related
function _export_postgres_config() {
    local _cfg_file="${1}"
    eval "$(grep "^database:" -A10 "${_cfg_file}" | sed -n -E 's/^ +([^:]+): *(.+)$/\1=\2/p')" || return $?
    export _DBHOST="${hostname}"
    export _DBPORT="${port}"
    export _DBNAME="${name}"
    export _DBUSER="${username}"
    if [[ "${password}" =~ [a-zA-Z0-9] ]]; then # to exclude '********'
        export PGPASSWORD="${password}"
    fi
}

function _update_db_config() {
    local _cfg_file="${1}"
    local _dbname="${2}"
    local _dbusr="${3:-"nexus"}"
    local _dbpwd="${4:-"${_dbusr}123"}"
    local _dpport="${5:-"5432"}"
    local _dirpath="${6:-"."}"
    [ -z "${_cfg_file}" ] && _cfg_file="./config.yml"
    [ ! -s "${_cfg_file}" ] && _cfg_file="$(find ${_dirpath%/} -maxdepth 3 -type f -name 'config.yml' 2>/dev/null | sort -V | tail -n1)"
    [ -z "${_cfg_file}" ] && return 12

    cat <<EOF >"${_cfg_file}"
$(sed -n '/^database:/q;p' ${_cfg_file})
database:
  type: postgresql
  hostname: $(hostname -f)
  port: ${_dpport}
  name: ${_dbname}
  username: ${_dbusr}
  password: ${_dbpwd}
EOF
}

### API related
function _api_out() {
    local _rc="$1"
    local _stdout_file="${2}"
    if [ ! -s "${_stdout_file}" ]; then
        return ${_rc}
    fi
    if [ ${_rc} -eq 0 ]; then
        cat "${_stdout_file}" | _sortjson
    else
        cat "${_stdout_file}"
    fi
    return ${_rc}
}

function f_api_status_wait() {
    local __doc__="Wait until the status is not PENDING"
    local _status_path="${1}" #/rest/integration/applications/${_app_name}/evaluations/status/${_statusId}"
    local _iq_url="${2}"
    local _interval="${3:-3}"
    local _how_many="${4:-60}"
    [ -z "${_iq_url}" ] && _iq_url="$(_get_iq_url)"
    for i in $(seq 1 ${_how_many}); do
        sleep ${_interval}
        local _http_code="$(_curl -o "${_TMP%/}/f_api_status_wait_$$.json" -w "%{http_code}" "${_iq_url%/}/${_status_path#/}")"
        _log "INFO" "http_code: ${_http_code}"
        # NOTE: maybe IQ does not no return 404 status from HDS?
        if grep '"status":"PENDING"' "${_TMP%/}/f_api_status_wait_$$.json"; then
            continue
        fi
        cat "${_TMP%/}/f_api_status_wait_$$.json"
        _log "INFO" "Completed."
        break
    done
}

function f_api_config() {
    local __doc__="/api/v2/config"
    local _d="$1"
    local _path="$2"
    local _method="${3:-"GET"}"
    local _content_type="${4}"
    local _url="${_IQ_URL%/}/api/v2/config${_path}"
    local _cmd="_curl -X \"${_method}\""
    if [[ "${_d}" =~ ^property= ]]; then
        _url="${_url}?${_d}"
    elif [ -n "${_d}" ]; then
        _cmd="_curl -X \"PUT\" -H \"Content-Type: application/json\" -d '${_d}'"
    fi
    #echo "${_cmd}"
    eval "${_cmd} ${_url}" || return $?
}

# f_api_policies | grep "Security-Critical" -B1
function f_api_policies() {
    local __doc__="GET /api/v2/policies"
    local _url="${_IQ_URL%/}/api/v2/policies"
    _curl "${_url}" | _sortjson || return $?
}

function f_api_orgId() {
    local __doc__="Get organization Internal ID from /api/v2/organizations (or create)"
    local _org_name="${1:-"Sandbox Organization"}"
    local _create="${2}"
    local _parent_org="${3:-"Root Organization"}"
    [ -z "${_org_name}" ] && return 11
    local _org_int_id="$(_curl "${_IQ_URL%/}/api/v2/organizations" --get --data-urlencode "organizationName=${_org_name}" | JSON_SEARCH_KEY="organizations.id" _sortjson)"
    if [ -z "${_org_int_id}" ] && [[ "${_create}" =~ ^[yY] ]]; then
        local _parent_org_id="$(_curl "${_IQ_URL%/}/api/v2/organizations" --get --data-urlencode "organizationName=${_parent_org}" | JSON_SEARCH_KEY="organizations.id" _sortjson)"
        if [ -z "${_parent_org_id}" ]; then
            if [ "${_parent_org}" == "Root Organization" ]; then
                _parent_org_id="ROOT_ORGANIZATION_ID"
            else
                _log "WARN" "Failed to find parent organization: ${_parent_org}"
                return 1
            fi
        fi
        _org_int_id="$(_curl "${_IQ_URL%/}/api/v2/organizations" -H "Content-Type: application/json" -d "{\"name\":\"${_org_name}\",\"parentOrganizationId\":\"${_parent_org_id}\"}" | JSON_SEARCH_KEY="id" _sortjson)" || return $?
        #_log "DEBUG" "Created organization: ${_org_int_id}"
    fi
    # If _org_int_id contains any space, it's not valid
    if [ -z "${_org_int_id}" ] || [[ "${_org_int_id}" =~ [[:space:]] ]]; then
        _log "ERROR" "Failed to find or create organization: ${_org_name} (${_org_int_id})"
        return 1
    fi
    echo "${_org_int_id}"
}

function f_api_appIntId() {
    local __doc__="Get application Internal ID from /api/v2/applications?publicId=\${_app_pub_id}"
    local _app_pub_id="${1}"
    local _iq_url="${2}"
    [ -z "${_iq_url}" ] && _iq_url="$(_get_iq_url "${_IQ_URL%/}")"
    if [ -n "${_app_pub_id}" ]; then
        _curl "${_iq_url%/}/api/v2/applications" --get --data-urlencode "publicId=${_app_pub_id}" | JSON_SEARCH_KEY="applications.id" _sortjson
    else
        _curl "${_iq_url%/}/api/v2/applications" | JSON_SEARCH_KEY="applications" _sortjson | JSON_SEARCH_KEY="id,publicId" _sortjson
    fi
}

function f_api_create_app() {
    local __doc__="Create an application with /api/v2/applications"
    local _app_pub_id="${1}"
    local _create_under_org="${2:-"Sandbox Organization"}"
    local _iq_url="${3}"
    [ -z "${_iq_url}" ] && _iq_url="$(_get_iq_url "${_IQ_URL%/}")"
    if [ -z "${_app_pub_id}" ]; then
        _log "WARN" "Application public ID is required. Using 'sandbox-application'"
        _app_pub_id="sandbox-application"
        sleep 2
    fi
    local _org_int_id="$(f_api_orgId "${_create_under_org}" "Y")"
    [ -z "${_org_int_id}" ] && return 11
    local _app_int_id="$(f_api_appIntId "${_app_pub_id}")"
    if [ -n "${_app_int_id}" ]; then
        _log "INFO" "Not creating ${_app_pub_id} as it already exists."
        return 0
    fi
    _curl "${_iq_url%/}/api/v2/applications" -H "Content-Type: application/json" -d '{"publicId":"'${_app_pub_id}'","name": "'${_app_pub_id}'","organizationId": "'${_org_int_id}'"}'
}

function f_api_role_mapping() {
    local __doc__="map an external user/group to IQ organisation/application and role"
    local _role_name="$1"
    local _external_id="$2" # login username, LDAP/AD groupname etc.
    local _apporg_name="${3:-"Root Organization"}"
    local _user_or_group="${4:-"group"}"
    local _app_or_org="${5:-"organization"}" # or 'application'
    local _iq_url="${6}"
    [ -z "${_iq_url}" ] && _iq_url="$(_get_iq_url "${_IQ_URL%/}")"
    local _role_int_id="$(_curl "${_iq_url%/}/api/v2/roles" | python -c "import sys,json
a=json.loads(sys.stdin.read())
for r in a['roles']:
    if '${_role_name}'.lower() == r['name'].lower():
        print(r['id'])
        break")"
    if [ -z "${_role_int_id}" ] || [ -z "${_external_id}" ]; then
        _curl "${_iq_url%/}/api/v2/roles" | python -m json.tool | grep '"name"'
        return $?
    fi
    _log "INFO" "Using Role Internal Id = ${_role_int_id} ..."
    local _int_id="$(_curl "${_iq_url%/}/api/v2/${_app_or_org}s" --get --data-urlencode "${_app_or_org}Name=${_apporg_name}" | python -c "import sys,json
a=json.loads(sys.stdin.read())
print(a['${_app_or_org}s'][0]['id'])")" || return $?
    if [ -z "${_int_id}" ]; then
        _curl "${_iq_url%/}/api/v2/${_app_or_org}s" | python -m json.tool | grep '"name"'
        return $?
    fi
    _log "INFO" "Using ${_app_or_org} Internal Id = ${_int_id} ..."
    _curl "${_iq_url%/}/api/v2/roleMemberships/${_app_or_org}/${_int_id}/role/${_role_int_id}/${_user_or_group}/${_external_id}" -X PUT
    _curl "${_iq_url%/}/api/v2/roleMemberships/${_app_or_org}/${_int_id}" | python -c "import sys,json
a=json.loads(sys.stdin.read())
for r in a['memberMappings']:
    if '${_role_int_id}' == r['roleId']:
        print(json.dumps(r['members'], indent=2))
        break"
}

# purl/componentIdentifier examples:
# pkg:maven/tomcat/tomcat-util@5.5.23?type=jar | pkg:pypi/apache-beam@2.8.0?extension=zip | pkg:pypi/tensorflow@2.0.0?extension=whl&qualifier=cp37-cp37m-manylinux2010_x86_64
# pkg:maven/org.apache.beam/beam-model-fn-execution@2.52.0?classifier=javadoc&type=jar
#{"componentIdentifier":{"format":"maven","coordinates":{"groupId":"tomcat","artifactId":"tomcat-util","version":"5.5.23","extension":"jar"}}}
function _gen_comp_id() {
    local __doc__="https://help.sonatype.com/iqserver/automating/rest-apis/using-other-supported-formats-with-the-rest-api"
    local _component_identifier="$1"
    local _no_version="$2"  # TODO: for Component Versions Rest API
    local _format="$3"      # TODO: for Component Versions Rest API
    local _comp_id=""
    local _purl=""
    if [[ "${_component_identifier}" =~ ^pkg ]]; then
        _comp_id="{\"packageUrl\":\"${_component_identifier}\"}"
        _purl="${_component_identifier}"
    elif [[ "${_component_identifier}" =~ ^[0-9a-f]+$ ]]; then
        _comp_id="{\"hash\":\"${_component_identifier}\"}"
    elif [[ "${_component_identifier}" =~ packageUrl ]]; then
        _comp_id="$(echo "${_component_identifier}" | tr -d ' ')"
    elif [[ "${_component_identifier}" =~ ^" "*([^:\{ ]+)" "*:" "*([^: ]+)" "*:" "*([^: ]+)" "*$ ]]; then
        # NOTE: Assuming 'maven'. Do not need to do ${BASH_REMATCH[1]//.//}
        _purl="pkg:maven/${BASH_REMATCH[1]}/${BASH_REMATCH[2]}@${BASH_REMATCH[3]}?type=jar"
        _comp_id="{\"packageUrl\":\"${_purl}\"}"
        #_comp_id="{\"componentIdentifier\":{\"format\":\"maven\",\"coordinates\":{\"groupId\":\"${BASH_REMATCH[1]}\",\"artifactId\":\"${BASH_REMATCH[2]}\",\"version\":\"${BASH_REMATCH[3]}\",\"extension\":\"jar\"}}}"
    elif [[ "${_component_identifier}" =~ ^" "*([^:\{ ]+)" "*:" "*([^: ]+)" "*:" "*([^: ]+)" "*:" "*([^: ]+)" "*$ ]]; then
        _purl="pkg:maven/${BASH_REMATCH[1]}/${BASH_REMATCH[2]}@${BASH_REMATCH[4]}?type=${BASH_REMATCH[3]}"
        _comp_id="{\"packageUrl\":\"${_purl}\"}"
    elif [[ "${_component_identifier}" =~ ^" "*([^:\{ ]+)" "*:" "*([^: ]+)" "*:" "*([^: ]+)" "*:" "*([^: ]+)" "*:" "*([^: ]+)" "*$ ]]; then
        _purl="pkg:maven/${BASH_REMATCH[1]}/${BASH_REMATCH[2]}@${BASH_REMATCH[5]}?classifier=${BASH_REMATCH[4]}&type=${BASH_REMATCH[3]}"
        _comp_id="{\"packageUrl\":\"${_purl}\"}"
    elif [[ "${_component_identifier}" =~ ^" "*([^:\{ ]+)" "*:" "*([^: ]+)" "*$ ]]; then
        local _groupId="${BASH_REMATCH[1]}"
        local _artifactId="${BASH_REMATCH[2]}"
        if [[ "${_no_version}" =~ ^[yY] ]]; then
            # TODO: Assuming 'maven' without version
            _comp_id="{\"format\":\"${_format}\",\"coordinates\":{\"groupId\":\"${_groupId}\",\"artifactId\":\"${_artifactId}\"}}"
        else
            # NOTE: Assuming 'npm'
            _purl="pkg:npm/${_groupId}@${_artifactId}"
            _comp_id="{\"packageUrl\":\"${_purl}\"}"
        fi
    elif [[ "${_component_identifier}" =~ coordinates ]]; then
        _comp_id="{\"componentIdentifier\":${_component_identifier}}" # NOTE: don't need "hash":null, ?
    else
        _log "WARN" "Unsupported Component Identifier: ${_component_identifier}"
        return 1
    fi
    echo "${_comp_id}"
}
function _gen_comp_ids(){
    local _comp_ids_like_string="$1"
    local _no_version="$2"  # for Maven
    local _comp_id=""
    local _tmp_comp_id=""
    local -a _comp_like_ids=()
    IFS=',' read -r -a _comp_like_ids <<< "${_comp_ids_like_string}"
    for comp_like_id in "${_comp_like_ids[@]}"; do
        [ -z "${comp_like_id}" ] && continue
        _tmp_comp_id="$(_gen_comp_id "${comp_like_id}")" || return $?
        [ -z "${_comp_id}" ] && _comp_id="{${_tmp_comp_id}}" || _comp_id="${_comp_id},{${_tmp_comp_id}}"
    done
    echo "${_comp_id}"
}

#f_api_comp_details "pkg:maven/log4j/log4j@1.2.12?type=jar"
#f_api_comp_details '{"packageUrl":"pkg:npm/@accordproject/concerto-analysis@3.24.1"}'
#f_api_comp_details '{"packageUrl":"pkg:pypi/ruff@0.15.5?extension=whl&qualifier=py3-none-macosx_11_0_arm64"}'
#f_api_comp_details '{"packageUrl":"pkg:pypi/opencv-python-headless@5.1.0.95?extension=whl&qualifier=cp37-abi3-manylinux_2_28_x86_64"}'
#f_api_comp_details '{"packageUrl":"pkg:pypi/jpype1@1.8.1*"}'
#f_api_comp_details '{"packageUrl":"pkg:golang/golang.org/x/crypto@v0.54.0"}'
#f_api_comp_details 'b0e4da108211e81700433e167ced88e6296b1def'
#f_api_comp_details 'ipaddr.js : 2.3.0' # assuming npm
#f_api_comp_details 'pkg:npm/%40asyncapi/specs@v6.11.2' # assuming npm
#f_api_comp_details "$(_purl_from_file "boto3-1.44.17-py3-none-any.whl")"
function f_api_comp_details() {
    local __doc__="Call Component Details API https://help.sonatype.com/en/component-details-rest-api.html"
    local _component_identifier="$1"
    local _comp_id="$(_gen_comp_id "${_component_identifier}")" || return $?
    [ -z "${_comp_id}" ] && return 11
    local _iq_url="$(_get_iq_url "${_IQ_URL%/}")" || return $?
    _log "INFO" "/api/v2/components/details with '{\"components\":[${_comp_id}]}' ..."
    _curl "${_iq_url%/}/api/v2/components/details" -H "Content-Type: application/json" -d '{"components":['${_comp_id}']}' | _sortjson
}

# E.g. boto3-1.44.17-py3-none-any.whl, jpype1-1.8.1-cp39-cp39-manylinux_2_24_x86_64.manylinux_2_28_x86_64.whl
function _purl_from_file() {
    local file="$1"
    local base=""
    local extension=""
    case "${file}" in
        *.whl)
            base="${file%.whl}"
            extension="whl"
            ;;
        *.tar.gz)
            base="${file%.tar.gz}"
            extension="tar.gz"
            ;;
        *)
            return 1
            ;;
    esac
    [[ "${base}" =~ ^([^-/]+)-([^-]+)-?(.*)$ ]] || return 1
    local _pkg="${BASH_REMATCH[1]}"
    local _ver="${BASH_REMATCH[2]}"
    local _qualifier="${BASH_REMATCH[3]}"
    if [ -n "${_qualifier}" ]; then
        _qualifier="&qualifier=${_qualifier}"
    fi
    echo "pkg:pypi/${_pkg}@${_ver}?extension=${extension}${_qualifier}"
}

#f_api_comp_versions '{"format":"maven","coordinates":{"artifactId":"tomcat-util","groupId":"tomcat"}}'
#f_api_comp_versions '{"format":"golang","coordinates":{"name":"github.com/alecthomas/participle"}}'
#f_api_comp_versions '{"format":"golang","coordinates":{"name":"github.com/alecthomas/participle"}}'
#f_api_comp_versions '{"packageUrl":"pkg:npm/%40asyncapi/specs"}'
#f_api_comp_versions '{"packageUrl":"pkg:conda/harfbuzz"}'
#f_api_comp_versions '{"packageUrl":"pkg:pypi/jpype1"}'
function f_api_comp_versions() {
    local __doc__="Call Component Versions API https://help.sonatype.com/iqserver/automating/rest-apis/component-versions-rest-api---v2"
    local _component_identifier_without_ver="$1"
    local _iq_url="$(_get_iq_url "${_IQ_URL%/}")" || return $?
    #local _comp_id="$(_gen_comp_id "${_component_identifier_without_ver}")" "Y" "format" || return $?
    _log "INFO" "/api/v2/components/versions with '${_component_identifier_without_ver}' ..."
    _curl -H "Content-Type: application/json" "${_iq_url%/}/api/v2/components/versions" -d ${_component_identifier_without_ver} | _sortjson
}

#f_api_remediate "pkg:maven/tomcat/tomcat-util@5.5.23?type=jar"
#f_api_remediate 'pkg:pypi/jaraco.logging@1.5?extension=whl&qualifier=py2.py3-none-any'
#f_api_remediate '{"format":"maven","coordinates":{"artifactId":"commons-beanutils","classifier":"","extension":"jar","groupId":"commons-beanutils","version":"20020520"}}'  # not sure if this still works 
# Example of bash command to check duplicate hashes:
#   _hashes="$(cat hashes.txt | while read _h; do echo -n '{"hash":"'${_h}'"},'; done)"
#   _curl -H "Content-Type: application/json" "${_iq_url%/}/api/v2/components/details" -d'{"components":['${_hashes%,}']}' | grep -i hash
function f_api_remediate() {
    local __doc__="Call Remediation API. If maven, GAV or pkg:maven/groupId/artifactId@version?type=jar. https://help.sonatype.com/iqserver/automating/rest-apis/component-remediation-rest-api---v2 (next-no-violations, next-non-failing)"
    # identificationSource = Manual, Sonatype, Sonatype-Artifactory
    # NOTE: Even remediate (not scan), it still accesses HDS:
    #   Starting request: GET https://clm.sonatype.com/rest/component/summary?componentIdentifier=
    #   Starting request: GET https://clm.sonatype.com/rest/ci/componentDetails/list?componentIdentifier=
    #   Starting request: POST https://clm.sonatype.com/rest/component/dependencies
    local _component_identifier="$1"
    # NOTE: "/api/v2/components/remediation/organization/ROOT_ORGANIZATION_ID" is acceptable as well
    local _app_pub_id="${2-"sandbox-application"}"    # if "", uses ROOT_ORGANIZATION_ID
    local _scanId="${3}"   # as per doc this is optional, so if "", not setting
    local _stage="${4-"operate"}"   # as per doc this is optional, so if "", not setting
    local _comp_id="$(_gen_comp_id "${_component_identifier}")" || return $?
    local _iq_url="$(_get_iq_url "${_IQ_URL%/}")" || return $?
    local _purl=""
    local _need_comp_details=false
    if [[ "${_component_identifier}" =~ ^pkg ]]; then
        _purl="${_component_identifier}"
    elif [[ "${_component_identifier}" =~ ^[0-9a-f]+$ ]]; then
        _need_comp_details=true
    elif [[ "${_component_identifier}" =~ ^([^ :]+)\ *:\ *([^ :]+)\ *:\ *([^ :]+)$ ]]; then
        # NOTE: do not need to do ${BASH_REMATCH[1]//.//}
        _purl="pkg:maven/${BASH_REMATCH[1]}/${BASH_REMATCH[2]}@${BASH_REMATCH[3]}?type=jar"
    fi
    local _app_int_id=""
    if [ -n "${_app_pub_id}" ]; then
        _app_int_id="$(f_api_appIntId "${_app_pub_id}")" || return $?
        _log "INFO" "Using '${_app_pub_id}' Internal Id = ${_app_int_id} ..."
    fi

    # NOTE: IQ API is inconsistent. Remediation API does not accept hash, so getting purl from the component details.
    if [ -n "${_comp_id}" ]; then
        _log "INFO" "/api/v2/components/details with '{\"components\":[${_comp_id}]}' ..."
        _curl -H "Content-Type: application/json" "${_iq_url%/}/api/v2/components/details" -d '{"components":['${_comp_id}']}' | tee ${_TMP%/}/${FUNCNAME[0]}_comp_details_$$.out
        if [ -s ${_TMP%/}/${FUNCNAME[0]}_comp_details_$$.out ]; then
            if [ -z "${_purl}" ]; then
                # TODO: replace with non python
                _purl="$(cat ${_TMP%/}/${FUNCNAME[0]}_comp_details_$$.out | python -c "import sys,json
a=json.loads(sys.stdin.read())
print(a['componentDetails'][0]['component']['packageUrl'])")"
                _log "INFO" "Using packageUrl \"${_purl}\""
            fi
            if ${_need_comp_details}; then
                if [ -z "${_purl}" ]; then
                    _log "ERROR" "Couldn't find packageUrl from the result output."
                    cat ${_TMP%/}/${FUNCNAME[0]}_comp_details_$$.out
                    return 1
                fi
                _comp_id="{\"packageUrl\":\"${_purl}\"}"
            fi
        fi
    fi
    local _opts=""
    [ -n "${_stage}" ] && _opts="${_opts}&stageId=${_stage}"
    [ -n "${_scanId}" ] && _opts="${_opts}&identificationSource=Manual&scanId=${_scanId}"
    if [ -n "${_app_int_id}" ]; then
        _log "INFO" "/api/v2/components/remediation/application/${_app_int_id}?${_opts} with ${_comp_id} ..."
        _curl -H "Content-Type: application/json" "${_iq_url%/}/api/v2/components/remediation/application/${_app_int_id}?${_opts}" -d "${_comp_id}"
    else
        _log "INFO" "/api/v2/components/remediation/organization/ROOT_ORGANIZATION_ID?${_opts} with ${_comp_id} ..."
        _curl -H "Content-Type: application/json" "${_iq_url%/}/api/v2/components/remediation/organization/ROOT_ORGANIZATION_ID?${_opts}" -d "${_comp_id}"
    fi
}

function f_api_vul_details() {
    local __doc__="Call Vulnerability Details API https://help.sonatype.com/en/vulnerability-details-rest-api.html"
    local _vul_id="$1"
    [ -z "${_vul_id}" ] && return 11
    local _iq_url="$(_get_iq_url "${_IQ_URL%/}")" || return $?
    _log "INFO" "/api/v2/vulnerabilities with '${_vul_id}' ..."
    _curl "${_iq_url%/}/api/v2/vulnerabilities/${_vul_id}" -H "Content-Type: application/json" | _sortjson
}

function f_api_nxiq_rescan() {
    local __doc__="Call Promote/promotion/move API. https://help.sonatype.com/iqserver/automating/rest-apis/promote-scan-rest-api---v2"
    local _app_pub_id="${1:-"sandbox-application"}"
    local _stage="${2-"build"}"
    local _scanId="${3}"
    local _promo_stage="${4:-"${_stage}"}"

    local _iq_url="$(_get_iq_url "${_IQ_URL%/}")" || return $?
    local _app_int_id="$(f_api_appIntId "${_app_pub_id}")" || return $?
    _log "INFO" "Using application Internal Id = ${_app_int_id} for ${_app_pub_id} ..."
    if [ -z "${_scanId}" ] || [ -z "${_stage}" ]; then
        local _results="$(_curl "${_iq_url%/}/api/v2/reports/applications/${_app_int_id}" -H "Content-Type: application/json")" || return $?
        [ -z "${_stage}" ] && return
        # TODO: shouldn't use python as container doesn't have it.
        local _repo_data_path="$(echo "${_results}" | python -c "import sys,json
a=json.loads(sys.stdin.read())
for r in a:
    if '${_stage}' == r['stage']:
        print(r['reportDataUrl'])
        break")"
        if [[ "${_repo_data_path}" =~ .+/([^/]+)/raw ]]; then
            _scanId="${BASH_REMATCH[1]}"
            _log "INFO" "Using scanId for stage = ${_stage} ..."
        else
            return
        fi
    fi
    _log "INFO" "/api/v2/evaluation/applications/${_app_int_id}/promoteScan with '{\"scanId\":\"${_scanId}\",\"targetStageId\":\"${_stage}\"}' ..."
    # TODO: shouldn't use python as container doesn't have it.
    local _statusUrl="$(_curl "${_iq_url%/}/api/v2/evaluation/applications/${_app_int_id}/promoteScan" -H "Content-Type: application/json" -d '{"scanId":"'${_scanId}'","targetStageId":"'${_promo_stage}'"}' | python -c "import sys,json
a=json.loads(sys.stdin.read())
print(a['statusUrl'])")"
    if [ -z "${_statusUrl}" ]; then
        _log "ERROR" "promoteScan did not return 'statusUrl'"
        return 1
    fi
    f_api_status_wait "${_statusUrl}" "${_iq_url}" || return $?
    # TODO: shouldn't use python as container doesn't have it.
    local _report_path="$(cat "${_TMP%/}/f_api_status_wait_$$.json" | python -c "import sys,json
a=json.loads(sys.stdin.read())
print(a['reportHtmlUrl'])")"
    _log "INFO" "Report URL: ${_iq_url%/}/${_report_path}"
}

#f_api_eval "sandbox-application" "pkg:npm/word@0.3.0:"
#f_api_eval "sandbox-application" '"packageUrl":"pkg:npm/awaitly-postgres@0.1.1","packageUrl":"pkg:npm/%40evolvconsulting/evolv-coder-lite@1.2.0","packageUrl":"pkg:npm/autotel-mcp@5.0.1","packageUrl":"pkg:npm/executable-stories-vitest@6.1.1","packageUrl":"pkg:npm/autotel-terminal@13.0.1","packageUrl":"pkg:npm/awaitly-postgres@17.0.1"'
function f_api_eval() {
    local __doc__="Useful API to evaluate multiple components /api/v2/evaluation/applications/\${_app_int_id}"
    local _app_pub_id="${1:-"sandbox-application"}"
    local _comp_id_like_string="${2}"   # {comp_like_id},{comp_like_id},...  comp_like_id can be a purl, hash, or even 'groupId:artifactId:version' (assuming maven)
    local _app_int_id="$(f_api_appIntId "${_app_pub_id}")" || return $?
    local _comp_id="$(_gen_comp_ids "${_comp_id_like_string}")"
    [ -z "${_comp_id}" ] && return 11
    local _iq_url="$(_get_iq_url "${_IQ_URL%/}")" || return $?
    _log "INFO" "/api/v2/evaluation/applications/${_app_int_id} with '{\"components\":[${_comp_id}]}' ..."
    local _results="$(_curl "${_iq_url%/}/api/v2/evaluation/applications/${_app_int_id}" -H "Content-Type: application/json" -d '{"components":['${_comp_id}']}')" || return $?
    if [ -z "${_results}" ]; then
        _log "ERROR" "No results from evaluation API"
        return 1
    fi
    _resultsUrl="$(echo "[${_results}]" | JSON_SEARCH_KEY="resultsUrl" _sortjson)"
    if [ -z "${_resultsUrl}" ]; then
        _log "ERROR" "No resultsUrl in evaluation API response"
        echo "Response: ${_results}"
        return 1
    fi
    echo "# curl -f -u \"${_IQ_CRED:-"${_ADMIN_USER}:${_ADMIN_PWD}"}\" \"${_iq_url%/}/${_resultsUrl}\" -o ./result.json"
}

function f_api_malware_eval() {
    local __doc__="https://help.sonatype.com/en/malware-defense-evaluate-api.html This can be used to find hash."
    local _format="${1}"
    local _package_urls="${2}"   # {package_url1},{package_url2}, not supporting hash at this moment
    local _comp_id="$(_gen_comp_ids "${_package_urls}")"
    [ -z "${_comp_id}" ] && return 11
    local _iq_url="$(_get_iq_url "${_IQ_URL%/}")" || return $?
    _log "INFO" "/api/v2/malware-defense/evaluate with '{\"format\":\"${_format}\",\"components\":[${_comp_id}]}' ..."
    local _results="$(_curl "${_iq_url%/}/api/v2/malware-defense/evaluate" -H "Content-Type: application/json" -d '{"format":"'${_format}'","components":['${_comp_id}']}')" || return $?
    if [ -z "${_results}" ]; then
        _log "ERROR" "No results from evaluation API"
        return 1
    fi
    echo "${_results}" | _sortjson
}

function f_api_eval_scm() {
    local __doc__="/api/v2/evaluation/applications/\${_app_int_id}"
    local _app_pub_id="${1}"
    local _branch="${2}"
    local _stage="${3:-"source"}"
    local _app_int_id="$(f_api_appIntId "${_app_pub_id}")" || return $?
    local _iq_url="$(_get_iq_url "${_IQ_URL%/}")" || return $?
    _log "INFO" "/api/v2/evaluation/applications/${_app_int_id}/sourceControlEvaluation with '{\"stageId\":\"${_stage}\",\"branchName\":\"${_branch}\"}' ..."
    _curl "${_iq_url%/}/api/v2/evaluation/applications/${_app_int_id}/sourceControlEvaluation" -H "Content-Type: application/json" -d '{"stageId":"'${_stage}'","branchName":"'${_branch}'"}' | _sortjson
}

function f_api_eval_firewall() {
    local __doc__="POST /api/v2/firewall/components/{repositoryManagerId}/{repositoryId}/evaluate (https://help.sonatype.com/en/firewall-evaluation-api.html)"
    local _repository_manager_id="${1}" # This is "id" in /api/v2/firewall/repositoryManagers
    local _repository_id="${2}"
    local _purl="${3}"   # "pkg:maven/commons-fileupload/commons-fileupload@1.0",
    local _hash="${4}"   # 2366159e25523d99e96d05211a2fa5399c938735
    local _format="${5}" # maven2
    #local _pathname="${6}"  # "commons-fileupload/commons-fileupload/1.0/commons-fileupload-1.0.jar"
    if [ -z "${_repository_manager_id}" ]; then
        f_api_repositories_config
        return $?
    fi
    if [ -z "${_repository_id}" ]; then
        f_api_repositories_config "${_repository_manager_id}"
        return $?
    fi
    if [ -z "${_purl}" ] && [ -z "${_pathname}" ]; then
        _log "ERROR" "PURL or Pathname is required ( https://help.sonatype.com/en/package-url-and-component-identifiers.html )"
        return 1
    fi
    if [ -z "${_hash}" ]; then
        f_api_comp_details '{"packageUrl":"'${_purl}'"}'
        return $?
    fi
    if [ -z "${_format}" ] && [ -n "${_purl}" ]; then
        [[ "${_purl}" =~ ^pkg:([^/]+)/ ]] && _format="${BASH_REMATCH[1]}"
        if [ "${_format}" == "maven" ]; then
            _format="maven2"
        fi
    fi
    cat <<EOF >${_TMP%/}/${FUNCNAME[0]}_comp_$$.json
{
  "format":"${_format}",
  "components":
  [
    {
      "packageUrl":"${_purl}",
      "hash":"${_hash}"
    }
  ]
}
EOF
    local _iq_url="$(_get_iq_url "${_IQ_URL%/}")" || return $?
    _log "INFO" "/api/v2/firewall/components/${_repository_manager_id}/${_repository_id}/evaluate with ${_TMP%/}/${FUNCNAME[0]}_comp_$$.json ..."
    _curl "${_iq_url%/}/api/v2/firewall/components/${_repository_manager_id}/${_repository_id}/evaluate" -H "Content-Type: application/json" -d@${_TMP%/}/${FUNCNAME[0]}_comp_$$.json | _sortjson
}

function f_api_report_history() {
    local __doc__="API to get report history from /api/v2/reports/applications/{applicationId}/history"
    local _app_pub_id="${1:-"sandbox-application"}"
    local _iq_url="$(_get_iq_url "${_IQ_URL%/}")" || return $?
    local _app_int_id="$(f_api_appIntId "${_app_pub_id}" "${_iq_url}")" || return $?
    _curl "${_iq_url%/}/api/v2/reports/applications/${_app_int_id}/history" -H "Content-Type: application/json" | _sortjson
}

function f_api_success_metrics() {
    local __doc__="API to get Success Metrics *Weekly* report from /api/v2/reports/metrics"
    local _first_date_str="${1:-"1 week ago"}"
    local _last_date_str="${2:-"1 week ago"}"
    # Require gnu date
    local _date="date"
    if [ -n "$(type -P gdate)" ]; then
        _date="gdate"
    fi
    local _firstTimePeriod="$(eval "${_date} -d \"${_first_date_str}\" \"+%G-W%V\"")"
    local _lastTimePeriod="$(eval "${_date} -d \"${_last_date_str}\" \"+%G-W%V\"")"
    # -H "Accept: text/csv" for generating the report in CSV format
    local _iq_url="$(_get_iq_url "${_IQ_URL%/}")" || return $?
    _curl "${_iq_url%/}/api/v2/reports/metrics" -d "{\"timePeriod\":\"WEEK\",\"firstTimePeriod\":\"${_firstTimePeriod}\",\"lastTimePeriod\":\"${_lastTimePeriod}\",\"applicationIds\":[],\"organizationIds\":[]}"
}

function f_api_repositories_config() {
    local __doc__="API: GET /api/v2/firewall/repositories/configuration/{repositoryManagerId}"
    local _repository_manager_id="${1}"
    local _iq_url="$(_get_iq_url "${_IQ_URL%/}")" || return $?
    if [ -z "${_repository_manager_id}" ]; then
        _curl "${_iq_url%/}/api/v2/firewall/repositoryManagers" | _sortjson
        return $?
    fi
    _curl "${_iq_url%/}/api/v2/firewall/repositories/configuration/${_repository_manager_id}" -o "${_TMP%/}/${FUNCNAME[0]}_$$.json"
    _api_out "$?" "${_TMP%/}/${FUNCNAME[0]}_$$.json"
    return $?
}

function f_api_repository_results() {
    local __doc__="Experimental Repository Results API: POST /api/experimental/repositories/{ownerType: repository_container|repository_manager|repository}/{ownerId}/results/details"
    local _owner_type_id="${1}"
    local _search_param_json="${2}"
    local _iq_url="$(_get_iq_url "${_IQ_URL%/}")" || return $?
    if [ -z "${_owner_type_id}" ]; then
        _log "ERROR" "Owner Type/ID is required. (eg: repository_container/{id}, repository_manager/{id}, or repository/{repositoryId})"
        echo "Use f_api_repositories_config"
        echo "Use f_api_repositories_config {id}\""
        return 1
    fi
    if [ -z "${_search_param_json}" ]; then
        _log "WARN" "Search parameter JSON is required. Using the below:"
        _search_param_json="{\"page\": 1,\"pageSize\": 10, \"matchStateFilters\": [\"MATCH_STATE_ALL\"], \"violationStateFilters\": [\"VIOLATION_STATE_ALL\"], \"searchFilters\": [{\"filterableField\": \"POLICY_NAME\", \"value\": \"Security-Critical\"}],\"sortFields\": [{\"sortableField\": \"QUARANTINE_TIME\", \"asc\": false, \"sortPriority\": 1}]}"
        echo "${_search_param_json}" && sleep 2
    fi
    echo ${_search_param_json} >${_TMP%/}/${FUNCNAME[0]}_search_param_$$.json
    _curl "${_iq_url%/}/api/experimental/repositories/${_owner_type_id}/results/details" -H "Content-Type: application/json" -d@"${_TMP%/}/${FUNCNAME[0]}_search_param_$$.json" -o "${_TMP%/}/${FUNCNAME[0]}_$$.json"
    _api_out "$?" "${_TMP%/}/${FUNCNAME[0]}_$$.json"
    return $?
}

function f_api_audit() {
    local __doc__="/api/v2/auditLogs?startUtcDate=&endUtcDate="
    local _startUtcDate="${1}"
    local _endUtcDate="${2}"
    local _saveTo="${3}"
    [ -z "${_startUtcDate}" ] && _startUtcDate="$(date -u "+%Y-%m-%d")"
    [ -z "${_endUtcDate}" ] && _endUtcDate="$(date -u "+%Y-%m-%d")"
    [ -z "${_saveTo}" ] && _saveTo="./audit-${_startUtcDate}.log"
    local _iq_url="$(_get_iq_url "${_IQ_URL%/}")" || return $?
    _curl "${_iq_url%/}/api/v2/auditLogs?startUtcDate=${_startUtcDate}&endUtcDate=${_endUtcDate}" -o "${_saveTo}"
}

### Misc. setup functions
#_CLM_STAGING="Y" f_config_update
function f_config_update() {
    local _baseUrl="${1:-"${_IQ_URL}"}"
    local _no_wait="${2}"
    if ! f_api_config '{"baseUrl":"'${_baseUrl%/}'/","forceBaseUrl":false}' &>/dev/null; then
        if [ -z "${_no_wait}" ] && [ -n "${_IQ_URL%/}" ] && type _wait_url &>/dev/null; then
            _wait_url "${_IQ_URL%/}"
        fi
        f_api_config '{"baseUrl":"'${_baseUrl%/}'/","forceBaseUrl":false}' || return $?
    fi
    #f_api_config '{"firewallWaiverDashboardAndRenew":true}'    # from v204?
    #TODO: INSERT INTO insight_brain_ods.system_configuration_property VALUES (gen_random_uuid(), 'firewallWaiverDashboardAndRenew', 'true');
    #f_api_config 'property=hdsUrl'
    if [[ "${_CLM_STAGING}" =~ ^[yY] ]]; then
        f_api_config '{"hdsUrl":"https://clm-staging.sonatype.com/"}'
    else
        f_api_config '{"hdsUrl":"https://clm.sonatype.com/"}'
    fi
    f_api_config '{"enableDefaultPasswordWarning":false}'
    f_api_config '{"sessionTimeout":120}' # between 3 and 120
    #f_api_config "" "/features/internalFirewallOnboardingEnabled" "POST"  # to enable
    f_api_config "" "/features/internalFirewallOnboardingEnabled" "DELETE" &>/dev/null # this one can return 400
    #curl -u "admin:admin123" "${_IQ_URL%/}/api/v2/config/features/internalFirewallOnboardingEnabled" -X DELETE #POST
    #curl -u "admin:admin123" "${_IQ_URL%/}/api/v2/config/features/defaultBranchMonitoring" -X DELETE #POST
}

function f_create_testuser() {
    local __doc__="Add/Create a test IQ user with test-role"
    local _username="${1:-"testuser"}"
    local _password="${2:-"${_username}123"}"
    local _apporg_name="${3-"Root Organization"}" # NOTE: Sometimes no 'Root Organization'
    local _app_or_org="${4:-"organization"}"
    if _apiS "/rest/user" '{"firstName":"'${_username}'","lastName":"test","email":"'${_username}'@example.com","username":"'${_username}'","password":"'${_password}'"}'; then
        _log "INFO" "Created user '${_username}'"
    fi
    # shellcheck disable=SC2089
    local _pay_load_common='"name":"test-role","description":"test_role_desc","permissionCategories":[{"displayName":"Administrator","permissions":[{"id":"VIEW_ROLES","displayName":"View","description":"All Roles","allowed":false},{"id":"ACCESS_AUDIT_LOG","displayName":"Access","description":"Audit Log","allowed":false}]},{"displayName":"IQ","permissions":[{"id":"MANAGE_PROPRIETARY","displayName":"Edit","description":"Proprietary Components","allowed":false},{"id":"CLAIM_COMPONENT","displayName":"Claim","description":"Components","allowed":false},{"id":"WRITE","displayName":"Edit","description":"IQ Elements","allowed":true},{"id":"READ","displayName":"View","description":"IQ Elements","allowed":true},{"id":"EDIT_ACCESS_CONTROL","displayName":"Edit","description":"Access Control","allowed":false},{"id":"EVALUATE_APPLICATION","displayName":"Evaluate","description":"Applications","allowed":true},{"id":"EVALUATE_COMPONENT","displayName":"Evaluate","description":"Individual Components","allowed":false},{"id":"ADD_APPLICATION","displayName":"Add","description":"Applications","allowed":true},{"id":"MANAGE_AUTOMATIC_APPLICATION_CREATION","displayName":"Manage","description":"Automatic Application Creation","allowed":false},{"id":"MANAGE_AUTOMATIC_SCM_CONFIGURATION","displayName":"Manage","description":"Automatic Source Control Configuration","allowed":false}]},{"displayName":"Remediation","permissions":[{"id":"WAIVE_POLICY_VIOLATIONS","displayName":"Waive","description":"Policy Violations","allowed":false},{"id":"CHANGE_LICENSES","displayName":"Change","description":"Licenses","allowed":false},{"id":"CHANGE_SECURITY_VULNERABILITIES","displayName":"Change","description":"Security Vulnerabilities","allowed":false},{"id":"LEGAL_REVIEWER","displayName":"Review","description":"Legal obligations for components licenses","allowed":false},{"id":"CREATE_PULL_REQUESTS","displayName":"Create","description":"Pull requests","allowed":false}]}]'
    # The above uses single quotes, so writing to a file and then using curl -d@file is easier than using -d '...'
    echo '{"id":null,'${_pay_load_common}'}' >${_TMP%/}/f_create_testuser_role_$$.json

    if ! _curl "${_IQ_URL%/}/api/v2/roles" -H "Content-Type: application/json" -d@${_TMP%/}/f_create_testuser_role_$$.json; then
        _log "WARN" "'/api/v2/roles' API did not work. Trying old rest '/rest/security/roles' ..."
        # old IQ does not have role create/delete API
        echo '{"builtIn":false,'${_pay_load_common}'}' >${_TMP%/}/f_create_testuser_role_rest_$$.json
        _apiS "/rest/security/roles" ${_TMP%/}/f_create_testuser_role_rest_$$.json || return $?
    fi
    _log "INFO" "Created role 'test-role'"
    if [ -n "${_apporg_name}" ]; then
        f_api_role_mapping "test-role" "${_username}" "${_apporg_name}" "user" "${_app_or_org}" || return $?
        _log "INFO" "Mapped 'test-role' for '${_username}' (user) with '${_apporg_name}' (${_app_or_org})"
        _log "    " "${_IQ_URL%/}/assets/index.html#/roles"
        if [ "${_app_or_org}" == "application" ]; then
            _log "INFO" "To test some scan with ${_username}"
            _log "    " "    f_prep_maven_pom_for_scan"
            _log "    " "    _IQ_CRED=\"${_username}:${_password}\" f_cli . \"${_apporg_name}\""
        fi
    fi
}

function f_setup_https() {
    local __doc__="Modify config files to enable SSL/TLS/HTTPS"
    # https://guides.sonatype.com/iqserver/technical-guides/iq-secure-connections/
    local _p12="${1}" # If empty, will use *.standalone.localdomain cert.
    local _port="${2:-8470}"
    local _pwd="${3:-"password"}"
    local _alias="${4}"
    local _base_dir="${5:-"${_BASE_DIR:-"."}"}"
    local _usr="${6:-${_SERVICE}}"
    local _fqdn="$(hostname -f)"
    [[ "${_IQ_URL}" =~ https?://([^:/]+) ]] && _fqdn="${BASH_REMATCH[1]}"

    local _jar_file="$(find "${_base_dir%/}" -maxdepth 3 -type f -name 'nexus-iq-server*.jar' -o -name 'insight-brain-service*-server.jar' 2>/dev/null | sort -V | tail -n1)"
    [ -z "${_jar_file}" ] && return 11
    local _cfg_file="./config.yml"
    [ ! -s "${_cfg_file}" ] && _cfg_file="$(find ${_base_dir%/} -maxdepth 3 -type f -name 'config.yml' 2>/dev/null | sort -V | tail -n1)"
    [ -z "${_cfg_file}" ] && return 12

    # If never started no "sonatype-work/clm-server"
    [ -d "${_base_dir%/}/sonatype-work/clm-server" ] || mkdir -p -v "${_base_dir%/}/sonatype-work/clm-server/cert"
    # Using sonatypeWork as upgrading breaks this IQ.
    if [ -s "${_base_dir%/}/sonatype-work/clm-server/keystore.p12" ]; then
        _p12="${_base_dir%/}/sonatype-work/clm-server/keystore.p12"
        _log "INFO" "${_p12} exits. reusing ..."
        sleep 1
    else
        if [ -n "${_p12}" ]; then
            cp -v -f "${_p12}" "${_base_dir%/}/sonatype-work/clm-server/keystore.p12" || return $?
            _p12="${_base_dir%/}/sonatype-work/clm-server/keystore.p12"
        else
            _p12="${_base_dir%/}/sonatype-work/clm-server/keystore.p12"
            curl -sSf -L -o "${_p12}" "${_DL_URL%/}/misc/standalone.localdomain.p12" || return $?
            _log "INFO" "No P12 file specified. Downloaded standalone.localdomain.p12 ..."
            _fqdn="local.standalone.localdomain"
        fi
        [ -n "${_usr}" ] && chown "${_usr}" "${_p12}" && chmod 600 "${_p12}"
    fi

    if [ -z "${_alias}" ] && which keytool &>/dev/null; then
        _alias="$(keytool -list -v -keystore ${_base_dir%/}/sonatype-work/clm-server/keystore.p12 -storetype PKCS12 -storepass "${_pwd}" 2>/dev/null | _sed -nr 's/Alias name: (.+)/\1/p')"
        _log "INFO" "Using '${_alias}' as alias name..."
        sleep 1
    fi

    _log "INFO" "Updating ${_cfg_file} ..."
    if [ ! -s ${_cfg_file}.orig ]; then
        cp -p ${_cfg_file} ${_cfg_file}.orig || return $?
    fi
    if grep -qE '^\s*-\s*type:\s*https' ${_cfg_file}; then
        _log "ERROR" "Looks like https is already configured."
        return 1
    fi
    # Need to escape '/' in the path
    local _workdir_escaped="$(echo "${_base_dir%/}/sonatype-work/clm-server" | _sed 's@[/]@\\/@g')"
    local _lines="    - type: https\n      port: ${_port}\n      keyStorePath: ${_workdir_escaped%/}\/keystore.p12\n      keyStorePassword: ${_pwd}\n      certAlias: ${_alias}"
    # TODO: currently replacing only the first match with "0,/" (so not doing for admin port)
    _sed -i -r "0,/^(\s*applicationConnectors:.*)$/s//\1\n${_lines}/" ${_cfg_file}

    _log "INFO" "Please restart service.
Also update _IQ_URL. For example: export _IQ_URL=\"https://${_fqdn}:${_port}/\""
    echo "To check the SSL connection:
    curl -svf -k \"https://${_fqdn}:${_port}/\" -o/dev/null 2>&1 | grep 'Server certificate:' -A 5"
    # TODO: generate pem file and trust
    #_trust_ca "${_ca_pem}" || return $?
    _log "INFO" "To trust this certificate, _trust_ca \"\${_ca_pem}\""
}

function f_setup_oauth2_oidcserver() {
    local __doc__="Setup OAuth2/OIDC for IQ v198+"
    local _oidc_url="${1:-"http://localhost:9998/"}"
    local _client_id="${2:-"web"}"
    local _client_secret="${3:-"secret"}"
    if ! f_api_config "" "/features/OAUTH2_ENABLED" "POST"; then
        _log "WARN" "Failed to enable OAUTH2_ENABLED feature. Ignore this WARN if it's already enabled (non 400 HTTP Status)."; sleep 3
    fi

    if _curl "${_IQ_URL%/}/api/v2/config/oidc"; then
        _log "WARN" "OIDC might be already configured."; sleep 3
    fi

    #    if ! f_api "/service/rest/internal/ui/oauth2" '{"idpJwksUrl":"'${_oidc_url%/}'/keys","idpJwsAlgorithm":"RS256","idpJwks":"","usernameClaim":"preferred_username","firstNameClaim":"given_name","lastNameClaim":"family_name","emailClaim":"email","groupsClaim":"groups","exactMatchClaims":{},"clientId":"'${_client_id}'","clientSecret":"'${_client_secret}'","idpAuthorizationUrl":"'${_oidc_url%/}'/auth","idpLogoutUrl":"'${_oidc_url%/}'/end_session","idpTokenUrl":"'${_oidc_url%/}'/oauth/token","authorizationCustomParams":{},"tokenRequestCustomParams":{}}' "PUT"; then
    _curl "${_IQ_URL%/}/api/v2/config/oidc" -X PUT -H "Content-Type: application/json" \
        -d '{
               "oauth2Configuration": {
                 "idpIssuer": "'${_oidc_url}'",
                 "idpJwksUrl": "'${_oidc_url%/}'/keys",
                 "idpJwsAlgorithm": "RS256",
                 "usernameClaim": "preferred_username",
                 "firstNameClaim":"given_name",
                 "lastNameClaim":"family_name",
                 "groupsClaim": "groups",
                 "emailClaim": "email"
               },
               "oidcConfiguration": {
                 "idpIssuer": "'${_oidc_url}'",
                 "clientId": "'${_client_id}'",
                 "clientSecret": "'${_client_secret}'",
                 "idpAuthorizationUrl": "'${_oidc_url%/}'/auth",
                 "idpTokenUrl": "'${_oidc_url%/}'/oauth/token"
               }
             }' || return $?
    _log "INFO" "OIDC configuration is set. Please test with the OIDC"
    _log "INFO" "f_config_update might be needed to update baseUrl for callback URL."
}

function f_setup_saml_simplesaml() {
    local __doc__="Setup SAML for SimpleSAML server."
    local _name="${1:-"simplesaml"}"
    local _idp_metadata="${2:-"${_TMP%/}/idp_metadata.xml"}"
    local _host="${3:-"localhost"}"
    local _port="${4:-"2080"}"
    # Check if it's already setup
    _curl "${_IQ_URL%/}/api/v2/config/saml" 2>/dev/null
    if [ $? -eq 0 ]; then
        _log "INFO" "SAML is already setup."
        return 0
    fi
    if [ ! -s "${_idp_metadata}" ]; then
        _log "ERROR" "Missing IDP metadata file (_idp_metadata): ${_idp_metadata}"
        _log "     " "Please execute 'f_start_saml_server \"\" \"\" \"${_IQ_URL%/}/api/v2/config/saml/metadata\"'"
        return 1
    fi
    if ! _curl "${_IQ_URL%/}/api/v2/config/saml" -X PUT -F identityProviderXml=@${_idp_metadata} -F samlConfiguration="{\"identityProviderName\":\"${_name}\",\"entityId\":\"${_IQ_URL%/}/api/v2/config/saml/metadata\",\"usernameAttributeName\":\"uid\",\"firstNameAttributeName\":\"givenName\",\"lastNameAttributeName\":\"sn\",\"emailAttributeName\":\"eduPersonPrincipalName\",\"groupsAttributeName\":\"Groups\",\"validateResponseSignature\":false,\"validateAssertionSignature\":false}"; then
        _log "WARN" "If SAML is already configured, please try 'DELETE /api/v2/config/saml' first."
        return 1
    fi
    _log "INFO" "SAML configuration is set."
    _log "    " "To map a role: f_api_role_mapping 'developer' 'ipausers' 'Sandbox Organization' 'group' 'organization'"
}

# NOTE: Use the setup_nexus3_repo.sh:f_start_ldap_server() to start GLAuth
#_LDAP_GROUP_MAPPING_TYPE="STATIC" f_setup_ldap_glauth     # For STATIC group mapping
function f_setup_ldap_glauth() {
    local __doc__="Setup LDAP for GLAuth server."
    local _name="${1:-"glauth"}"
    local _host="${2:-"localhost"}"
    local _port="${3:-"8389"}" # 636
    #[ -z "${_LDAP_PWD}" ] && _log "WARN" "Missing _LDAP_PWD" && sleep 3
    local _server_id="$(_apiS "/rest/config/ldap" | JSON_SEARCH_KEY="id,name" _sortjson | sed -nE 's/([^,]+),'${_name}'$/\1/p')"
    local _um_id="null"
    if [ -z "${_server_id}" ]; then
        _server_id="$(_apiS "/rest/config/ldap" '{"id":null,"name":"'${_name}'"}' | JSON_SEARCH_KEY="id" _sortjson)" || return $?
        [ -z "${_server_id}" ] && return 111
        #nc -z ${_host} ${_port} || return $?
        _apiS "/rest/config/ldap/${_server_id}/connection" '{"id":null,"serverId":"'${_server_id}'","protocol":"LDAP","hostname":"'${_host}'","port":'${_port}',"searchBase":"dc=standalone,dc=localdomain","authenticationMethod":"SIMPLE","saslRealm":null,"systemUsername":"admin@standalone.localdomain","systemPassword":"'${_LDAP_PWD:-"secret12"}'","connectionTimeout":30,"retryDelay":30}' "PUT" | _sortjson || return $?
    else
        _um_id="\"$(_apiS "/rest/config/ldap/${_server_id}/userMapping" | JSON_SEARCH_KEY="id" _sortjson)\""
    fi

    # userFilter="ou=ipausers"
    if [ "${_LDAP_GROUP_MAPPING_TYPE}" == "STATIC" ]; then
        _apiS "/rest/config/ldap/${_server_id}/userMapping" '{"id":'${_um_id}',"serverId":"'${_server_id}'","userBaseDN":"ou=users","userObjectClass":"posixAccount","userFilter":"","userIDAttribute":"uid","userRealNameAttribute":"cn","userEmailAttribute":"mail","userPasswordAttribute":"","groupBaseDN":"ou=users","groupObjectClass":"posixGroup","groupIDAttribute":"cn","groupMemberAttribute":"memberUid","groupMemberFormat":"${username}","userMemberOfGroupAttribute":"memberOf","groupMappingType":"STATIC","userSubtree":true,"groupSubtree":true,"dynamicGroupSearchEnabled":true}' "PUT"
    else
        _apiS "/rest/config/ldap/${_server_id}/userMapping" '{"id":'${_um_id}',"serverId":"'${_server_id}'","userBaseDN":"ou=users","userSubtree":true,"userObjectClass":"posixAccount","userFilter":"","userIDAttribute":"uid","userRealNameAttribute":"cn","userEmailAttribute":"mail","userPasswordAttribute":"","groupMappingType":"DYNAMIC","groupBaseDN":"","groupSubtree":true,"groupObjectClass":null,"groupIDAttribute":null,"groupMemberAttribute":null,"groupMemberFormat":null,"userMemberOfGroupAttribute":"memberOf","dynamicGroupSearchEnabled":true}' "PUT"
    fi | _sortjson || return $?
    # Dynamic/Static use admin to check if the user exists
    echo "To start glauth, execute f_start_ldap_server from setup_nexus3_repo.sh"
}

function f_deprecated_setup_ldap_freeipa() {
    local __doc__="Deprecated: Setup LDAP with freeIPA server"
    local _name="${1:-"freeIPA"}"
    local _host="${2:-"dh1.standalone.localdomain"}"
    local _port="${3:-"389"}"
    [ -z "${_LDAP_PWD}" ] && echo "Missing _LDAP_PWD" && return 1
    local _id="$(_apiS "/rest/config/ldap" '{"id":null,"name":"'${_name}'"}' | python -c "import sys,json;a=json.loads(sys.stdin.read());print(a['id'])")" || return $?
    [ -z "${_id}" ] && return 111
    _apiS "/rest/config/ldap/${_id}/connection" '{"id":null,"serverId":"'${_id}'","protocol":"LDAP","hostname":"'${_host}'","port":'${_port}',"searchBase":"cn=accounts,dc=standalone,dc=localdomain","authenticationMethod":"SIMPLE","saslRealm":null,"systemUsername":"uid=admin,cn=users,cn=accounts,dc=standalone,dc=localdomain","systemPassword":"'${_LDAP_PWD}'","connectionTimeout":30,"retryDelay":30}' "PUT" | python -m json.tool || return $?
    _apiS "/rest/config/ldap/${_id}/userMapping" '{"id":null,"serverId":"'${_id}'","userBaseDN":"cn=users","userSubtree":true,"userObjectClass":"person","userFilter":"","userIDAttribute":"uid","userRealNameAttribute":"cn","userEmailAttribute":"mail","userPasswordAttribute":"","groupMappingType":"DYNAMIC","groupBaseDN":"","groupSubtree":false,"groupObjectClass":null,"groupIDAttribute":null,"groupMemberAttribute":null,"groupMemberFormat":null,"userMemberOfGroupAttribute":"memberOf","dynamicGroupSearchEnabled":true}' "PUT" | python -m json.tool
}

function f_setup_forward_proxy() {
    local __doc__="Setup Forward Proxy for IQ"
    local _host="${1:-"localhost"}"
    local _port="${2:-"8080"}"
    local _nonProxyHosts_json="${3:-"[]"}" # JSON array of non-proxy hosts, e.g. ["localhost"]
    local _username="${3}"
    local _password="${4}"
    if [ -n "${_username}" ]; then
        _username="\"${_username}\""
    else
        _username="null"
    fi
    if [ -n "${_password}" ]; then
        _password="\"${_password}\""
    else
        _password="null"
    fi
    _curl "${_IQ_URL%/}/api/v2/config/httpProxyServer" -H "Content-Type: application/json" -X PUT -d '{"hostname":"'${_host}'","port":'${_port}',"username":'${_username}',"password":'${_password}',"passwordIsIncluded":true,"excludeHosts":'${_nonProxyHosts_json}'}' || return $?
    local _pid="$(ps auxwww | grep -E 'java .+nexus-iq-server.+ server' | grep -vw grep | awk '{print $2}' | tail -n1)"
    local _maybe_truststore=""
    if [ -n "${_pid}" ] && type jcmd &>/dev/null; then
        _maybe_truststore="$(jcmd "${_pid}" VM.system_properties | grep '^javax.net.ssl.trustStore' | cut -d'=' -f2)"
        if [ -z "${_maybe_truststore}" ]; then
            local _maybe_java_home="$(jcmd "${_pid}" VM.system_properties | grep '^java.home' | cut -d'=' -f2)"
            if [ -n "${_maybe_java_home}" ]; then
                _maybe_truststore="$(find "${_maybe_java_home%/}" -maxdepth 3 -type f -name 'cacerts' | head -n1)"
                [ $? -eq 0 ] &&
                    _maybe_truststore="${_maybe_java_home}/lib/security/cacerts"
            fi
        fi
    fi
    local _is_trusted=false
    if [ -n "${_maybe_truststore}" ]; then
        if type keytool &>/dev/null; then
            _log "INFO" "keytool -list -v -keystore \"${_maybe_truststore}\" -storepass changeit"
            if keytool -list -v -keystore "${_maybe_truststore}" -storepass changeit | grep -q '8E:02:9E:BC:26:0E:56:24:BE:15:96:3C:D0:BE:AC:56:01:D9:9B:16:17:A3:B9:C1:FD:01:02:F5:E2:B4:7A:EE'; then
                _log "INFO" "The proxy's CA certificate is already trusted in the ${_maybe_truststore}"
                _is_trusted=true
            fi
        fi
    fi
    if ! ${_is_trusted}; then
        _log "INFO" "Could not detect Java truststore."
        _log "INFO" "May need to trust the proxy's CA certificate by adding into Java 17 truststore."
        if [ -n "${_maybe_truststore}" ]; then
            echo "keytool -importcert -file ./proxy.crt -alias httpproxy -keystore \"${_maybe_truststore}\" -storepass changeit"
        else
            echo "# Find the proxy.crt from the /tmp/httpproxy_\$\$.log, then"
            echo 'keytool -importcert -file ./proxy.crt -alias httpproxy -keystore ${JAVA_HOME}/lib/security/cacerts -storepass changeit'
        fi
    fi
}

# after f_start_dummy_smtp
function f_setup_smtp_mailhog() {
    local _smtp_port="${1:-"1025"}"
    local _smtp_host="${2:-"localhost"}"
    local _from_addr="${3:-"smtptest@example.com"}"
    _apiS "/api/v2/config/mail" '{"startTlsEnabled":false,"sslEnabled":false,"hostname":"'${_smtp_host}'","username":null,"systemEmail":"'${_from_addr}'","port":'${_smtp_port}',"password":null,"passwordIsIncluded":true}' "PUT"
}

function f_setup_webhook() {
    local __doc__="Setup Webhook for IQ"
    local _url="${1}"
    local _name="${2:-"webhook-test"}"
    [ -z "${_url}" ] && return 11
    _apiS "/rest/config/webhook" "{\"eventTypes\":[\"Application Evaluation\",\"License Override Management\",\"Organization and Application Management\",\"Policy Management\",\"Security Vulnerability Override Management\",\"Violation Alert\",\"Waiver Request\"],\"url\":\"${_url}\",\"description\":\"${_name}\",\"secretKey\":\"\"}" || return $?
    echo ""
    if [[ "${_url}" =~ ^http://localhost:([0-9]+) ]]; then
        _log "INFO" "To test: nc -v -v -n -l ${BASH_REMATCH[1]}"
    fi
    _log "NOTE" "webhook uses HTTP proxy configured in IQ."
}

### Integration setup related ###

## Setup Source Control Management (SCM) for IQ
# 1. Create a repo on the SCM provider (e.g. "private-repo" on GitHub)
# 2. Create a token (e.g. "ghp_xxx" on GitHub) with appropriate permission (repo/admin:org etc.)
# 3. export _IQ_GIT_TOKEN="*******************", then run the function below:
# To setup Org only: f_setup_scm   # this will create 'github-org' with token
# To setup Org&app for github: f_setup_scm "github-org" "https://github.com/hajimeo/private-repo2"
# To setup Org&app for gitlab: f_setup_scm "gitlab-org" "https://gitlab.com/emijah/private-repo.git" "gitlab" "master"
# To setup Org&app for azure : f_setup_scm "azdevop-org" "https://dev.azure.com/hosako/_git/private-repo" "azure" "master"
# To setup Org&app for bitbucket : f_setup_scm "bitbucket-org" "https://bitbucket.org/emijaho/private-repo" "bitbucket" "master"
#
## Another way with Automatic Application Creation and Automatic Source Control Configuration
# - Setup an IQ organization's SCM configuration (which is specified in the Automatic Application Creation)
# - Create a git repository with just pom.xml file, and push to "main" branch
# - Modify the pom.xml to add a vulnerable dependency, and push to a new branch (eg. "vul-branch"), then create a PR
# - Scan the "main" branch with "build" stage
#   export _IQ_URL="$_IQ_SAAS_URL" _IQ_CRED="$_IQ_SAAS_USER:$_IQ_SAAS_PWD"
#   export GIT_URL="https://hajimeo:${_IQ_GIT_TOKEN}@github.com/hajimeo/private-repo2"
#   _IQ_CLI_VER="1.183.0-01" _IQ_APP_ID="private-repo2" _IQ_STAGE="build" f_cli
# - Switch to the new branch, then scan with "develop" stage
#   _IQ_CLI_VER="1.183.0-01" _IQ_APP_ID="private-repo2" _IQ_STAGE="develop" f_cli
#
# Not so useful, but to check the result:
#    f_api_audit    # but it contains only `"domain":"governance.evaluation.application","type":"evaluate" ... "stageId":"develop"'
function f_setup_scm() {
    local __doc__="Setup IQ SCM on the Organisation and app if _git_url is specified. Prerequisites: https://help.sonatype.com/en/automated-pull-requests.html#prerequisites-162507"
    local _org_name="${1}"
    local _git_url="${2}" # https://github.com/sonatype/support-apac-scm-test https://github.com/hajimeo/private-repo
    local _provider="${3:-"github"}"
    local _branch="${4:-"main"}"
    local _scm_user="${5}" # Some SCM provider (e.g. Azure and BitBucket) may require user name
    local _token="${6:-"${_IQ_GIT_TOKEN:-"${GIT_TOKEN}"}"}"
    local _parent_org="${7:-"${_IQ_PARENT_ORG}"}"
    [ -z "${_org_name}" ] && _org_name="${_provider:-"scmtest"}-org"

    # Automatic Source Control Configuration. It's OK if fails
    _log "INFO" "Enabling Automatic Source Control Configuration ..."
    _apiS "/rest/config/automaticScmConfiguration" '{"enabled":true}' "PUT"

    # Check if org exist, and if not, create
    local _org_int_id="$(f_api_orgId "${_org_name}" "Y")"
    [ -n "${_org_int_id}" ] || return 11
    # If would like to enable automatic application
    #_apiS "/rest/config/automaticApplications" '{"enabled":true,"parentOrganizationId":"'${_org_int_id}'"}' "PUT" || return $?

    local _parent_org_int_id
    if [ -n "${_parent_org}" ]; then
        _parent_org_int_id="$(f_api_orgId "${_parent_org}" "Y")"
        [ -n "${_parent_org_int_id}" ] || return 11
    else
        _parent_org="Root Organization"
        _parent_org_int_id="ROOT_ORGANIZATION_ID"
    fi

    local _existing_config="$(_curl "${_IQ_URL%/}/api/v2/sourceControl/organization/${_org_int_id}" 2>/dev/null)"
    if [ -n "${_existing_config}" ]; then
        _log "INFO" "SourceControl already exists for organization ${_org_name}:${_org_int_id}"
        echo "${_existing_config}" | _sortjson
    else
        if [ -z "${_token}" ]; then # and provider and default branch are required
            _log "ERROR" "No token specified. Please specify _token or _IQ_GIT_TOKEN or GITHUB_TOKEN."
            return 1
        fi

        # If _scm_user is not set and if the provider is "azure" or "bitbucket", try to get from the parent directory of the git_url
        if [ -z "${_scm_user}" ] && [[ "${_provider}" =~ ^(azure|bitbucket)$ ]]; then
            _scm_user="$(basename "$(dirname "${_git_url}")")"
            _log "INFO" "Using '${_scm_user}' as scm_user ..."
            sleep 1
        fi

        # https://help.sonatype.com/en/source-control-rest-api.html
        # NOTE: It seems the remediationPullRequestsEnabled is false for default (if null UI may not show as Inherited)
        #       Also, do we need to set "sshEnabled" to false?
        _log "INFO" 'Configuring organization: '${_org_int_id}' with "token":"********","provider":"'${_provider}'","baseBranch":"'${_branch}' ...'
        _curl "${_IQ_URL%/}/api/v2/sourceControl/organization/${_org_int_id}" -H "Content-Type: application/json" -d '{"token":"'${_token}'","provider":"'${_provider}'","baseBranch":"'${_branch}'","username":"'${_scm_user}'","remediationPullRequestsEnabled":true,"statusChecksEnabled":true,"pullRequestCommentingEnabled":true,"sourceControlEvaluationsEnabled":true,"sshEnabled":false}' || return $?
    fi

    if [ "${_git_url}" ]; then
        local _app_pub_id="$(basename "${_git_url}")"
        f_api_create_app "${_app_pub_id}" "${_org_name}" &>/dev/null
        local _app_int_id="$(f_api_appIntId "${_app_pub_id}")" || return $?
        [ -z "${_app_int_id}" ] && return 12

        local _existing_config="$(_curl "${_IQ_URL%/}/api/v2/sourceControl/application/${_app_int_id}" 2>/dev/null)"
        if [ -n "${_existing_config}" ]; then
            _log "INFO" "SourceControl already exists for application ${_app_pub_id}:${_app_int_id}"
            echo "${_existing_config}" | _sortjson
            return 0
        fi

        _curl "${_IQ_URL%/}/api/v2/sourceControl/application/${_app_int_id}" -H "Content-Type: application/json" -d '{"remediationPullRequestsEnabled":true,"statusChecksEnabled":true,"pullRequestCommentingEnabled":true,"sourceControlEvaluationsEnabled":true,"baseBranch":"'${_branch}'","repositoryUrl":"'${_git_url}'"}' | _sortjson || return $?

        _log "INFO" "If application is manually created, may need to scan the repository with 'source' stage (but may not work due to CLM-20570)"
        echo "    f_api_eval_scm \"${_app_pub_id}\" \"${_branch}\" \"source\""
        echo "NOTE: Form Maven, if scanner detects a. jar file, pom.xml is not utilised."
        echo "NOTE: if you face some strange SCM issue, try restarting IQ service or check 'git' config."
        #TODO: not sure if this is needed: curl -u admin:admin123 -sSf -X POST 'http://localhost:8070/api/v2/config/features/scan-pom-files-in-meta-inf-directory'
        cat <<'EOF' >/dev/null
# Typical git commands:
git clone https://emijaho@bitbucket.org/emijaho/private-repo.git

#git checkout master
_branch_name="mytest-$(date +"%Y%m%d%H%M%S")"
#git branch -a
git checkout -b ${_branch_name}
# modify pom.xml to add a vulnerable dependency
git add pom.xml
git commit -m "testing IQ scan for ${_branch_name}"
git push origin HEAD
# Then create a PR on the SCM provider's web console
EOF
    fi
}

function f_setup_jenkins() {
    local __doc__="Setup Jenkins, with Docker if _JENKINS_USE_DOCKER=Y"
    # @see: https://abrahamntd.medium.com/automating-jenkins-setup-using-docker-and-jenkins-configuration-as-code-897e6640af9d
    local _plugin_ver="${1:-"3.20.6-01"}"
    local _jenkins_ver="${2:-"2.462.3"}"
    local _jenkins_home="${3:-"/var/tmp/share/jenkins_home"}"
    local _use_docker="${4:-"${_JENKINS_USE_DOCKER}"}"

    if [ ! -d "${_jenkins_home%/}" ]; then
        mkdir -v -p -m 777 "${_jenkins_home%/}/tmp" || return $?
        chmod 777 ${_jenkins_home} || return $?
    fi

    local _jave="java"
    if [ -n "${JAVA_HOME}" ]; then
        _java="${JAVA_HOME%/}/bin/java"
    fi
    if ! ${_java} -version 2>&1 | grep -q 'build 17.'; then
        _log "ERROR" "Java is not found or not 17. Please export JAVA_HOME to Java 17."
        return 1
    fi

    cat <<'EOF' >"${_jenkins_home%/}/jenkins-configuration.yaml"
jenkins:
 securityRealm:
  local:
   allowsSignup: false
   users:
    — id: admin
     password: admin123
EOF
    if [[ "${_use_docker}" =~ ^[yY] ]]; then
        # Jenkins Docker could be a bit tedious to setup IQ because of the network setting in Docker
        _log "INFO" "Starting jenkins with Docker ..."
        docker run --rm -d -p 8080:8080 -p 50000:50000 -e JAVA_OPTS="-Djenkins.install.runSetupWizard=false" -e CASC_JENKINS_CONFIG="/var/jenkins_home/jenkins-configuration.yaml" -v ${_jenkins_home}:/var/jenkins_home --name=jenkins jenkins/jenkins:lts-jdk17 || return $?
        # If password is not set: docker exec jenkins cat /var/jenkins_home/secrets/initialAdminPassword
    else
        if [ ! -s "${_jenkins_home%/}/tmp/jenkins-${_jenkins_ver}.war" ]; then
            _log "INFO" "Downloading jenkins.war (${_jenkins_ver}) ..."
            curl -Sf -o "${_jenkins_home%/}/tmp/jenkins-${_jenkins_ver}.war" -L "https://get.jenkins.io/war-stable/${_jenkins_ver}/jenkins.war" || return $?
        fi
        export JENKINS_HOME="${_jenkins_home%/}" CASC_JENKINS_CONFIG="${_jenkins_home%/}/jenkins-configuration.yaml"
        #-Djava.util.logging.config.file=$HOME/Apps/jenkins-logging.properties
        eval "${_java} -Djenkins.install.runSetupWizard=false -jar ${_jenkins_home%/}/tmp/jenkins-${_jenkins_ver}.war &> /tmp/jenkins.log &"
    fi

    # NOTE: Creating ${_jenkins_home%/}/plugins and copying .hpi may fail with "Plugin is missing" errors
    if [ ! -s "${_jenkins_home%/}/tmp/nexus-jenkins-plugin-${_plugin_ver}.hpi" ]; then
        _log "INFO" "Downloading nexus-jenkins-plugin-${_plugin_ver}.hpi ..."
        curl -Sf -o "${_jenkins_home%/}/tmp/nexus-jenkins-plugin-${_plugin_ver}.hpi" -L "https://download.sonatype.com/integrations/jenkins/nexus-jenkins-plugin-${_plugin_ver}.hpi" || return $?
    fi

    _log "INFO" "Waiting http://localhost:8080/ ..."
    if _wait_url "http://localhost:8080/" "30" "2"; then
        if grep -q -w "${_plugin_ver}" ${_jenkins_home%/}/plugins/nexus-jenkins-plugin/META-INF/MANIFEST.MF; then
            _log "INFO" "nexus-jenkins-plugin-${_plugin_ver}.hpi was probably installed in ${_jenkins_home%/}/plugins/nexus-jenkins-plugin/ ..."
        else
            curl -sSf -o "${_jenkins_home%/}/tmp/jenkins-cli.jar" -L http://localhost:8080/jnlpJars/jenkins-cli.jar || return $?
            _log "INFO" "Installing nexus-jenkins-plugin-${_plugin_ver}.hpi and dependencies ..."
            ${_java} -jar ${_jenkins_home%/}/tmp/jenkins-cli.jar -s http://localhost:8080/ -auth admin:admin123 install-plugin file://${_jenkins_home%/}/tmp/nexus-jenkins-plugin-${_plugin_ver}.hpi workflow-api plain-credentials structs credentials bouncycastle-api || return $?
            _log "INFO" "Restarting jenkins ..."
            if [[ "${_use_docker}" =~ ^[yY] ]]; then
                docker restart jenkins || return $?
            else
                ${_java} -jar ${_jenkins_home%/}/tmp/jenkins-cli.jar -s http://localhost:8080/ -auth admin:admin123 safe-restart || return $?
            fi
        fi
    fi

    _log "INFO" "Checking logs (press Ctrl+C if looks OK)..."
    if [[ "${_use_docker}" =~ ^[yY] ]]; then
        docker logs -f jenkins
    else
        tail -f /tmp/jenkins.log
    fi
    cat <<'EOF'
# To configure Nexus IQ Server (jenkins_home/org.sonatype.nexus.ci.config.GlobalNexusConfiguration.xml):
    http://localhost:8080/manage/configure
# To configure maven / java:
    http://localhost:8080/configureTools/

EOF
    jobs -l
}

function f_setup_gitlab() {
    local __doc__="Setup GitLab with Docker"
    local _hostname="${1:-"gitlab.${_DOMAIN#.}"}"
    local _tag="${2:-"latest"}"
    local _port_pfx="${3-5900}"
    local _gitlab_home="${4:-"${HOME%/}/share/gitlab"}"
    # @see: https://docs.gitlab.com/ee/install/docker/installation.html#install-gitlab-by-using-docker-engine
    #docker pull gitlab/gitlab-ee:${_tag} || return $?
    if [ ! -d "${_gitlab_home}" ]; then
        mkdir -v -p ${_gitlab_home}/{config,logs,data} || return $?
        chmod -R 777 ${_gitlab_home} || return $?
    fi
    # nslookup does not use /etc/hosts
    if ! ping -c1 ${_hostname} &>/dev/null; then
        _log "WARN" "Please make sure ${_hostname} is resolvable."
        sleep 5
    fi
    # TODO: not completed
    docker run --detach \
        --privileged=true \
        --hostname "${_hostname}" \
        --env GITLAB_OMNIBUS_CONFIG="external_url='http://${_hostname}:$((_port_pfx + 80))';gitlab_rails['lfs_enabled']=true;gitlab_rails['initial_root_password']='${_ADMIN_PWD}'" \
        --publish $((_port_pfx + 443)):443 --publish $((_port_pfx + 80)):80 --publish $((_port_pfx + 22)):22 \
        --name gitlab \
        --restart always \
        --volume ${_gitlab_home}/config:/etc/gitlab:z \
        --volume ${_gitlab_home}/logs:/var/log/gitlab:z \
        --volume ${_gitlab_home}/data:/var/opt/gitlab:z \
        --shm-size 256m \
        gitlab/gitlab-ee:${_tag} || return $?
    _log "INFO" "Please wait for a few minutes for GitLab to start. (http://${_hostname}:$((_port_pfx + 80)))"
}

function f_setup_bitbucket() {
    local __doc__="TODO: Setup Bitbucket with Docker"
    echo "docker run --rm -d -v /var/tmp/share/bitbucket:/var/atlassian/application-data/bitbucket -p 7990:7990 -p 7999:7999 --name=bitbucket atlassian/bitbucket"
    cat <<'EOF'
1. Setup Bitbucket
    mkdir -p -m 777 /var/tmp/share/bitbucket
    docker run -v /var/tmp/share/bitbucket:/var/atlassian/application-data/bitbucket \
        --name=bitbucket -d -p 7990:7990 -p 7999:7999 atlassian/bitbucket:8.9.8
    # Or use: _setup_host.sh, f_bitbucket
2. Create a Project and a Repository
3. Create an access token 'http://localhost:7990/plugins/servlet/access-tokens/users/${_user}/manage'
    Write for Repository (read for Project)
4. Setup IQ SCM for Bitbucket-DC, then import this test-repo
5. Add something
    #git config --global user.name "${_user}"
    #git config --global user.email "${_user_email}"
    git clone http://${_user}:${_pwd}@localhost:7990/scm/test/test-repo.git
    cd test-repo
    git fetch; git pull
    # add something (eg: f_gen_npm_dummy_meta)
    git add --all
    git commit -m "Initial Commit"
    git push
EOF
}

function f_setup_bamboo() {
    local __doc__="TODO: Setup Bamboo with Docker (might be slow with M1 Mac)"
    cat <<'EOF'
1. Setup Bamboo (probably not bamboo-server)
    docker run --platform=linux/arm64 -v $(pwd):/var/atlassian/application-data/bamboo \
        --name=bamboo -d -p 54663:54663 -p 8085:8085 atlassian/bamboo:latest
    # TODO: create _setup_host.sh, f_bamboo for using just .jar
2. After completing the wizard:
    curl -O -u "admin" http://localhost:8085/agentServer/agentInstaller/atlassian-bamboo-agent-installer-11.0.5.jar
    $JAVA_HOME_17/bin/java -jar ./atlassian-bamboo-agent-installer-11.0.5.jar http://localhost:8085/agentServer/
    Then approve.
3. Install Sonatype Bamboo plugin from http://localhost:8085/plugins/servlet/upm
4. From the Bitbucket, create a "scoped" api token from https://id.atlassian.com/manage-profile/security/api-tokens
5. Setup Job and repository

EOF
}

function f_prep_maven_jar_for_scan() {
    local __doc__="Download a demo jar file for Maven scan"
    local _ver="${1:-"1.1.0"}"
    local _remote_url="${2:-"https://repo1.maven.org/maven2/"}"
    local _tmpdir="$(mktemp -d)" || return $?
    cd "${_tmpdir}" || return $?
    if [ ! -s "./maven-policy-demo-${_ver}.jar" ]; then
        curl -sSf -O "${_remote_url%/}/org/sonatype/maven-policy-demo/${_ver}/maven-policy-demo-${_ver}.jar" || return $?
    fi
}

function f_prep_maven_pom_for_scan() {
    local __doc__="TODO: generate a pom.xml with dependencies for Maven scan"
    local _tmpdir="$(mktemp -d)" || return $?
    cd "${_tmpdir}" || return $?
    # Example: https://github.com/sonatype/maven-policy-demo
    # https://help.sonatype.com/en/java-application-analysis.html#example--pom-xml
    # Does the pom.xml require `dependencyManagement`?
    cat <<'EOF' >./pom.xml
<project xmlns="http://maven.apache.org/POM/4.0.0" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:schemaLocation="http://maven.apache.org/POM/4.0.0 http://maven.apache.org/xsd/maven-4.0.0.xsd">
   <modelVersion>4.0.0</modelVersion>
   <groupId>org.example</groupId>
   <artifactId>ACME-Consumer</artifactId>
   <packaging>pom</packaging>
   <version>1.0-SNAPSHOT</version>
   <modules>
      <module>Consumer-Service</module>
      <module>Consumer-Data</module>
   </modules>
   <properties>
      <commons.version>2.6</commons.version>
   </properties>
   <dependencyManagement>
      <dependencies>
         <dependency>
            <groupId>commons-io</groupId>
            <artifactId>commons-io</artifactId>
            <version>${commons.version}</version>
         </dependency>
         <dependency>
            <groupId>org.example</groupId>
            <artifactId>ACME-data</artifactId>
            <version>1.0-SNAPSHOT</version>
         </dependency>
      </dependencies>
   </dependencyManagement>
</project>
EOF
}

#f_prep_dummy_npm_meta '{"@nestjs/cli": "^9.3.0"}'
function f_prep_npm_meta_for_scan() {
    local __doc__="Generate a dummy package.json for NPM scan"
    local _deps_json="${1:-"{\"lodash\":\"4.17.4\"}"}"
    local _remote_url="${2:-"https://registry.npmjs.org/"}"
    local _tmpdir="$(mktemp -d)" || return $?
    cd "${_tmpdir}" || return $?
    cat <<EOF >./package.json
{
  "name": "iq-npm-scan-demo",
  "version": "0.0.1",
  "description": "",
  "main": "index.js",
  "scripts": {
    "test": "echo \"Error: no test specified\" && exit 0"
  },
  "keywords": [],
  "author": "",
  "dependencies" : ${_deps_json},
  "license": "ISC"
}
EOF
    if type npm &>/dev/null; then
        npm install --package-lock-only --registry ${_remote_url%/} || return $?
        _log "INFO" "Please scan ./package-lock.json and ./package.json"
    else
        _log "INFO" "Please install npm and run 'npm install --package-lock-only'"
    fi
}

function f_prep_pypi_meta_for_scan() {
    cat <<EOF > requirements.txt
boto3-stubs>=1.41.0
pandas==1.5.3
PyYAML==6.0
six==1.16.0
EOF
}

function f_prep_yum_meta_for_scan() {
    local _tmpdir="$(mktemp -d)" || return $?
    cd "${_tmpdir}" || return $?
    echo "expat.x86_64                   2.2.5-13.el8                 @nexusiq-test" >./yum-packages.txt
    echo "expat.x86_64                   2.5.0-2.el9                  @nexusiq-test" >>./yum-packages.txt
}

function f_prep_golang_meta_for_scan() {
    local _tmpdir="$(mktemp -d)" || return $?
    cd "${_tmpdir}" || return $?
    cat <<'EOF' >./go.list
github.com/caddyserver/caddy/v2
cloud.google.com/go v0.54.0
cloud.google.com/go/bigquery v1.4.0
cloud.google.com/go/datastore v1.1.0
cloud.google.com/go/pubsub v1.2.0
EOF
}

function f_golang_versions() {
    local __doc__="Get available versions of the modules in the go.list by checking proxy.golang.org"
    local _go_list_file="${1:-"./go.list"}"
    [ ! -s "${_go_list_file}" ] && _log "ERROR" "'${_go_list_file}' not found." && return 1
    # The go command seems to use the below URL to get the list of versions
    # https://proxy.golang.org/github.com/cenkalti/backoff/@v/list
    while read -r line; do
        local _module="$(echo "${line}" | awk '{print $1}')"
        local _ver="$(echo "${line}" | awk '{print $2}')"
        if [ -n "${_module}" ] && [ -n "${_ver}" ]; then
            local _url="https://proxy.golang.org/${_module}/@v/list"
            local _versions="$(curl -sSf "${_url}")"
            echo "# ${_url}"
            if ! echo "${_versions}" | grep -q -w "${_ver}"; then
                echo "# ${_module} ${_ver} : NOT FOUND"
            fi
            echo "${_versions}"
        fi
    done <"${_go_list_file}"
}

function f_prep_docker_image_for_scan() {
    local __doc__="TODO: Incomplete. Generate an image for docker scanning"
    local _base_img="${1:-"alpine:latest"}" # dh1.standalone.localdomain:15000/alpine:3.7
    local _host_port="${2}"
    local _tag_to="${3:-"${_TAG_TO}"}"
    local _num_layers="${4:-"${_NUM_LAYERS:-"1"}"}" # Can be used to test overwriting image
    local _cmd="${6-"${r_DOCKER_CMD}"}"
    local _usr="${7:-"${_ADMIN_USER}"}"
    local _pwd="${8:-"${_ADMIN_PWD}"}"
    [ -z "${_cmd}" ] && _cmd="$(_docker_cmd)"
    [ -z "${_cmd}" ] && return 0 # If no docker command, just exist

    local _repo_tag="${_tag_to}"
    [ -n "${_host_port%/}" ] && _repo_tag="${_host_port%/}/${_tag_to}"
    if ${_cmd} images --format "{{.Repository}}:{{.Tag}}" | grep -qE "^${_repo_tag}$"; then
        _log "INFO" "'${_repo_tag}' already exists. Skipping the build ..."
        return
    fi

    # NOTE: docker build -f does not work (bug?)
    local _build_dir="${HOME%/}/${FUNCNAME[0]}_build_tmp_dir_$(date +'%Y%m%d%H%M%S')" # /tmp or /var/tmp fails on Ubuntu
    if [ ! -d "${_build_dir%/}" ]; then
        mkdir -v -p ${_build_dir} || return $?
    fi
    cd ${_build_dir} || return $?
    local _build_str="FROM ${_base_img}"
    # Crating random (multiple) layer. NOTE: 'CMD' doesn't create new layers.
    #echo -e "FROM alpine:3.7\nRUN apk add --no-cache mysql-client\nCMD echo 'Built ${_tag_to} from image:${_base_img}' > Dockerfile
    for i in $(seq 1 ${_num_layers}); do
        #\nRUN apk add --no-cache mysql-client
        _build_str="${_build_str}\nRUN echo 'Adding layer ${i} for ${_tag_to} at $(date +'%Y%m%d%H%M%S') (R${RANDOM})' > /var/tmp/layer_${i}"
    done
    echo -e "${_build_str}" >Dockerfile
    ${_cmd} build --rm -t ${_tag_to} .
    local _rc=$?
    cd - && mv -v ${_build_dir} ${_TMP%/}/
    if [ ${_rc} -ne 0 ]; then
        _log "ERROR" "'${_cmd} build --rm -t ${_tag_to} .' failed (${_rc}, ${_TMP%/}/$(basename "${_build_dir}"))"
        return ${_rc}
    fi
}

function f_prep_docker_image_for_scan_oras() {
    oras cp docker.io/library/alpine:latest --to-oci-layout ./alpine-layout || return $?
    tar -czvf alpine-oci.tgz ./alpine-layout
}

function f_prep_docker_image_for_scan_container() {
    container image pull alpine:latest || return $?
    container image save alpine:latest --platform linux/arm64 --output alpine.tar || return $?
    gzip alpine.tar
}

function f_prep_scan_target_for_proprietary_component() {
    local __doc__="As scan-<reportId>.xml.gz file can't be used for this test, generating a dummy jar file"
    local _path="${1:-"./"}"                # A/1/_work/8/s/all/target/some.class.com.all-1.0-SNAPSHOT.jar
    local _gen_file_name="${2:-"test.zip"}" # not a path
    local _dir="$(dirname "${_path}")"
    local _cwd="$(pwd)"
    local _tmpdir="$(mktemp -d)" || return $?
    cd "${_tmpdir}" || return $?
    # Not sure if mkdir is needed but just in case
    mkdir -v -p "${_dir#/}" || return $?
    _gen_dummy_jar "${_path#/}" || return $?
    zip -r "${_cwd%/}/${_gen_file_name}" . || return $?
    cd "${_cwd}" || return $?
}

function f_prep_project_for_reachability_npm() {
    local __doc__="https://help.sonatype.com/en/reachability-analysis.html Reachability analysis for NPM/Node.js/Javascript project"
    local _path="${1}"
    local _cwd="$(pwd)"
    if [ -z "${_path}" ]; then
        _path="$(mktemp -d)/npm-reachability-demo"
    fi
    local _dir="$(dirname "${_path}")"
    local _basename="$(basename "${_path}")"
    mkdir -p "${_path}" && cd "${_path}" || return $?
    cd "${_dir}" || return $?
    npm init -y
    npm install follow-redirects@1.14.6 || return $?
    cat <<'EOF' >./app.js
const { http } = require('follow-redirects');
http.get('http://example.com', (res) => {
  console.log('Got response: ' + res.statusCode);
});
EOF
    #cd "${_cwd}" || return $?
    #cd .. && zip -r ${_basename}.zip ${_basename}
    #echo "f_cli -rajs -rjs ** ./"   <<< doesn't work
    # TODO: scanning zip file is not working?
    #java -jar $HOME/.nexus_executable_cache/nexus-iq-cli-2.8.0-01.jar -i sandbox-application -s http://localhost:8070/ -a admin:admin123 -t build -rajs -rjs "packages/**" . -X
}

# TODO: create same for Java (maybe INT-10383 is the good example)
# IdeaProjects/work/misc/insight-scanner-call-flow-analyzer-test.zip
# $ mvn clean package
# NOTE: Create the component label "Security-Reachable" in an app, and create a policy with a constraint 'Label is "Security-Reachable"' (might be some UI bug)
# NOTE: scan with '-c' is probably obsoleted. Also if not fat/uber/shaded jar, specifying -rn with jar path does not work.
# java -jar ./latest.jar -s http://localhost:8070/ -a "admin:admin123" -i sandbox-application -t develop -ra -r ./iq_result_with_ra.json -k . | tee ./iq_cli_with_ra.out

function f_import_sbom() {
    local __doc__="https://help.sonatype.com/en/sbom-manager-api.html SBOM examples: https://help.sonatype.com/en/cyclonedx-rest-api.html#response-162417"
    local _sbom_file="${1}"
    local _app_pub_id="${2:-"sandbox-application"}"
    local _app_ver="${3}"
    local _app_int_id="$(f_api_appIntId "${_app_pub_id}")"
    if [ -z "${_app_int_id}" ]; then
        _log "ERROR" "Failed to get the application ID for '${_app_pub_id}'"
        return 1
    fi
    if [ -z "${_app_ver}" ]; then
        local _filename=$(basename -- "${_sbom_file}")
        _app_ver="${_filename%.*}_$(date +'%Y%m%d%H%M%S')"
    fi
    local _iq_url="$(_get_iq_url "${_IQ_URL%/}")" || return $?
    _curl "${_iq_url%/}/api/v2/sbom/import?ignoreValidationError=true" -F file="@${_sbom_file}" -F applicationId="${_app_int_id}" -F applicationVersion="${_app_ver}" -X POST
}

function f_webgoat_jar_scan() {
    local __doc__="Scan WebGoat jar file"
    local _ver="${1:-"2025.3"}"
    local _app_name="${2:-"sandbox-application"}"
    local _stage="${3:-"build"}"
    local _filename="webgoat-${_ver}.jar"
    if [ ! -s "${_TMP%/}/${_filename}" ]; then
        curl -o ${_TMP%/}/${_filename} -L "https://github.com/WebGoat/WebGoat/releases/download/v2025.3/${_filename}" || return $?
    fi
    f_cli "${_TMP%/}/${_filename}" "${_app_name}" "${_stage}" || return $?
}

function f_dummy_scans() {
    local __doc__="Generate dummy reports by scanning (dummy) scan targets against one application"
    local _scan_target="${1}"
    local _how_many="${2:-10}"
    #local _parallel="${3:-5}"  # Not used as can't scan in parallel for one application
    local _app_name="${3:-"sandbox-application"}"
    local _iq_stage="${4:-${_IQ_STAGE:-"build"}}" #develop|build|stage-release|release|operate
    local _create_under_org="${5-"${_CREATE_UNDER_ORG:-"Sandbox Organization"}"}"

    local _seq_start="${_SEQ_START:-1}"
    local _seq_end="$((_seq_start + _how_many - 1))"

    local _this_org_id=""
    if [ -n "${_create_under_org}" ]; then
        # Just in case, creating the base (under) organization
        _this_org_id="$(f_api_orgId "${_create_under_org}" "Y")"
        if [ -z "${_this_org_id}" ]; then
            _log "ERROR" "Failed to get the organization ID for '${_create_under_org}'"
            return 1
        fi
    fi
    # Just in case, creating the application
    f_api_create_app "${_app_name}" "${_this_org_id}" || return $?

    for i in $(eval "seq ${_seq_start} ${_seq_end}"); do
        local _this_scan_target="${_scan_target}"
        if [ -z "${_scan_target}" ]; then
            echo "test at $(date +'%Y-%m-%d %H:%M:%S')" >dummy.txt
            jar -cf ${_TMP%/}/dummy-${i}.jar dummy.txt || return $?
            rm -f dummy.txt
            _this_scan_target="${_TMP%/}/dummy-${i}.jar"
        fi

        _log "INFO" "Scanning for ${_app_name} against ${_this_scan_target} (${i}/${_seq_end}) ..."
        _SIMPLE_SCAN="Y" f_cli "${_this_scan_target}" "${_app_name}" "${_iq_stage}" || return $?

        if [ -z "${_scan_target}" ] && [ -s "${_this_scan_target}" ]; then
            rm -f "${_this_scan_target}"
        fi
    done
}

#export _IQ_URL="https://nxiqha-k8s.standalone.localdomain/"
#_CREATE_UNDER_ORG="test-org" f_dummy_orgs_apps_with_scans
#_NO_SCAN="Y" f_dummy_orgs_apps_with_scans "1000"    # To just create 1000 applications
#_NO_SCAN="Y" _IQ_CRED="testuser:testuser123" f_dummy_orgs_apps_with_scans "1000"
#_HOW_MANY_ORG="10" _IQ_CRED="testuser:testuser123" f_dummy_orgs_apps_with_scans "100"
#_SEQ_START="101" _HOW_MANY_ORG="10" _IQ_CRED="testuser:testuser123" f_dummy_orgs_apps_with_scans "100"
#_SCAN_TARGET="$HOME/Desktop/temp/jars/abbot-1.4.0.jar" f_dummy_orgs_apps_with_scans 2
function f_dummy_orgs_apps_with_scans() {
    local __doc__="Generate dummy organisations, applications with dummy scan"
    local _how_many="${1:-10}" # how many applications to create
    local _app_name_prefix="${2:-"dummy-app"}"
    local _org_name_prefix="${3:-"dummy-org"}"
    local _create_under_org="${4-"${_CREATE_UNDER_ORG:-"Sandbox Organization"}"}"
    local _scan_target="${5-"${_SCAN_TARGET}"}"   # If not given, use maven-policy-demo-1.3.0.jar
    local _iq_stage="${6:-${_IQ_STAGE:-"build"}}" #(source)|build|stage-release|release    #develop (and operate) is not in UI
    local _no_scan="${7-"${_NO_SCAN}"}"
    local _how_many_org="${8:-"${_HOW_MANY_ORG:-5}"}" # Used for parallel scan and also for number of orgs

    local _seq_start="${_SEQ_START:-1}"
    local _seq_end="$((_seq_start + _how_many - 1))"

    if [[ ! "${_no_scan}" =~ [yY] ]] && [ -z "${_scan_target}" ]; then
        if [ ! -s "${_TMP%/}/maven-policy-demo-1.3.0.jar" ]; then
            curl -o "${_TMP%/}/maven-policy-demo-1.3.0.jar" -L "https://repo1.maven.org/maven2/org/sonatype/maven-policy-demo/1.3.0/maven-policy-demo-1.3.0.jar" || return $?
        fi
        _scan_target="${_TMP%/}/maven-policy-demo-1.3.0.jar"
        _log "INFO" "No scan target is given. Using ${_scan_target}"
    fi
    if [ -n "${_create_under_org}" ]; then
        # Just in case, creating the base (under) organization
        f_api_orgId "${_create_under_org}" "Y" || return $?
    fi
    # Automatic applications was required but not any more
    #_apiS "/rest/config/automaticApplications" '{"enabled":true,"parentOrganizationId":"'${_under_org_int_id}'"}' "PUT" || return $?

    local _last_one=false
    local _counter=0
    if [ "${_how_many_org}" -gt "${_how_many}" ]; then
        _how_many_org="${_how_many}"
    fi
    _log "INFO" "Commencing ${_how_many} scans under ${_how_many_org} org(s) ..."
    for _not_in_use in $(eval "seq ${_seq_start} ${_seq_end}"); do
        for j in $(eval "seq 1 ${_how_many_org}"); do
            _dummy_orgs_apps_with_scans_inner "${_org_name_prefix}${j}" "${_app_name_prefix}${_counter}" "${_create_under_org}" "${_no_scan}" "${_scan_target}" "${_iq_stage}" &>${_TMP%/}/${FUNCNAME[0]}_last_${j}.out &
            _counter=$((_counter + 1))
            if [ ${_counter} -ge ${_how_many} ]; then
                _last_one=true
                _log "INFO" "Last Scan started (${_TMP%/}/${FUNCNAME[0]}_last_${j}.out) ... "
                break # reached to _how_many, so break the inner loop
            fi
        done &>/dev/null
        wait
        if ${_last_one}; then
            _log "INFO" "Last Scan output: ${_TMP%/}/${FUNCNAME[0]}_last_*.out"
            break
        else
            _log "INFO" "Scanned up to ${_counter}/${_how_many} ..."
        fi
    done
}

function _dummy_orgs_apps_with_scans_inner() {
    local _org_name="${1}"
    local _app_name="${2}"
    local _create_under_org="${3}"
    local _no_scan="${4}"
    local _scan_target="${5}"
    local _iq_stage="${6}"
    f_api_orgId "${_org_name}" "Y" "${_create_under_org}" >/dev/null || return $?
    f_api_create_app "${_app_name}" "${_org_name}" || return $?

    if [[ ! "${_no_scan}" =~ [yY] ]]; then
        _SIMPLE_SCAN="Y" f_cli "${_scan_target}" "${_app_name}" "${_iq_stage}"
    fi
}

### Misc.
function f_h2_console() {
    local __doc__="Start H2 Web Console. http://www.h2database.com/javadoc/org/h2/tools/Server.html"
    local _port="${1:-"8282"}"
    local _baseDir="${2}"
    local _h2_jar="${3}"
    local _h2_ver="${4:-"${_IQ_H2_VER:-"1.4.196"}"}"
    # NXRM3
    #Save Settings: Generic H2 (Embedded)
    #Driver: org.h2.Driver
    #JDBC URL: jdbc:h2:file:nexus
    #username: <LEAVE BLANK>
    #password: <LEAVE BLANK>
    if [ -z "${_baseDir}" ]; then
        if [ -d ./sonatype-work/clm-server/data ]; then
            _baseDir="./sonatype-work/clm-server/data"
        else
            local _ods_h2_db="$(find . -maxdepth 3 -type d -name "ods.h2.db" | head -n1)"
            if [ -n "${_ods_h2_db}" ]; then
                _baseDir="$(dirname ${_ods_h2_db})"
            else
                _baseDir="."
            fi
        fi
        _log "INFO" "Using ${_baseDir} as baseDir"
    fi
    if [ -z "${_h2_jar}" ]; then
        # Seems IQ jar doesn't have Server (ClassNotFoundException: org.h2.tools.Backup)
        #local _iq_jar="$(find . -maxdepth 1 -type f -name "nexus-iq-server-*.jar" | sort -V | tail -n1)"
        #if [ -s "${_iq_jar}" ]; then
        #    _h2_jar="${_iq_jar}"
        #else
        if [ ! -s "${_TMP%/}/h2-${_h2_ver}.jar" ]; then
            _log "INFO" "Downloading H2 ${_h2_ver} jar ..."
            curl -f -o ${_TMP%/}/h2-${_h2_ver}.jar "https://repo1.maven.org/maven2/com/h2database/h2/${_h2_ver}/h2-${_h2_ver}.jar" || return $?
        fi
        _h2_jar="${_TMP%/}/h2-${_h2_ver}.jar"
        #fi
        _log "INFO" "Using ${_h2_jar} ..."
    fi
    local _java="java" # In case needs to change to java 8 / java 17
    [ -n "${JAVA_HOME}" ] && _java="${JAVA_HOME%/}/bin/java"
    _log "INFO" "Starting H2 Console from \"${_baseDir}\" on http://localhost:${_webPort}/ ..."
    _log "INFO" "JDBC URL: jdbc:h2:./ods;DATABASE_TO_UPPER=FALSE;DB_CLOSE_DELAY=-1;LOCK_TIMEOUT=60000;MV_STORE=FALSE;DEFAULT_LOCK_TIMEOUT=600000;MV_STORE=FALSE;SCHEMA=insight_brain_ods (sa)"
    ${_java} -cp ${_h2_jar} org.h2.tools.Server -webPort ${_port} -baseDir "${_baseDir}" -webAllowOthers -tcpAllowOthers -pgAllowOthers
}

function f_psql() {
    local __doc__="Query against all assets or components by using nexus-store.properties"
    local _query="${1}" # Use '%FMT%'
    local _workingDirectory="${2:-"."}"
    local _psql_opts="${3-"${_PSQL_OPTS}"}" # -tAF,
    local _cfg_file="./config.yml"
    [ ! -s "${_cfg_file}" ] && _cfg_file="$(find ${_workingDirectory%/} -maxdepth 3 -type f -name 'config.yml' 2>/dev/null | sort -V | tail -n1)"
    _export_postgres_config "${_cfg_file}" || return $?
    local _cmd="psql -h ${_DBHOST} -p ${_DBPORT:-"5432"} -U ${_DBUSER} -d ${_DBNAME}"
    if [ -z "${_query}" ]; then
        # If no query, start the psql console
        ${_cmd}
        return $?
    fi

    ${_cmd} ${_psql_opts} -c "${_query}"
    return $?
}

function f_backup_postgresql() {
    local __doc__="Export the database from PostgreSQL (for testing upgrade)"
    local _exportTo="${1:-"./fullbackup_db_$(date +"%Y%m%d%H%M%S").sql.gz"}"
    local _workingDirectory="${2:-"."}"
    local _cfg_file="./config.yml"
    [ ! -s "${_cfg_file}" ] && _cfg_file="$(find ${_workingDirectory%/} -maxdepth 3 -type f -name 'config.yml' 2>/dev/null | sort -V | tail -n1)"
    _export_postgres_config "${_cfg_file}" || return $?
    PGGSSENCMODE=disable pg_dump -h ${_DBHOST} -p ${_DBPORT:-"5432"} -U ${_DBUSER} -d ${_DBNAME} -c -O -Z 6 -f "${_exportTo}" || return $?
    ls -l "${_exportTo}"
    echo "# gunzip -c ${_exportTo} | psql -h ${_DBHOST} -p ${_DBPORT:-"5432"} -U ${_DBUSER} -d ${_DBNAME}"
}

#f_set_log_level "org.apache.http.headers"
#f_set_log_level "org.jooq.tools.LoggerListener"
function f_set_log_level() {
    local __doc__="Set / Change some logger's log level (TODO: currently only localhost:8071)"
    local _log_class="${1}"
    local _log_level="${2:-"DEBUG"}"
    if [ -z "${_log_class}" ]; then
        _log "ERROR" "No logger class name is given."
        return 1
    fi
    curl -sSf -X POST -d "logger=${_log_class}&level=${_log_level}" "http://localhost:8071/tasks/log-level" || return $?
}

function f_setup_service() {
    local __doc__="Setup NXIQ as a service"
    # https://help.sonatype.com/iqserver/installing/running-iq-server-as-a-service#RunningIQServerasaService-systemd
    local _base_dir="${1:-"."}"
    local _usr="${2:-"$USER"}"
    local _num_of_files="${3:-4096}"
    local _svc_file="/etc/systemd/system/nexusiq.service"
    local _app_dir="$(readlink -f "${_base_dir%/}")"
    if [ ! -d "${_app_dir}" ]; then
        _log "ERROR" "App dir ${_app_dir} does not exist."
        return 1
    fi

    if [ ! -s ${_app_dir%/}/nexus-iq-server.sh ]; then
        _download_and_extract "https://raw.githubusercontent.com/hajimeo/samples/master/misc/nexus-iq-server.sh" "" "${_app_dir%/}" "" "${_usr}" || return $?
        chown ${_usr}: ${_app_dir%/}/nexus-iq-server.sh || return $?
        chmod u+x ${_app_dir%/}/nexus-iq-server.sh || return $?
    fi

    if [ -s ${_svc_file} ]; then
        _log "WARN" "${_svc_file} already exists. Overwriting..."
        sleep 3
    fi

    local _env="#env="
    #_env="Environment=\"JAVA_TOOL_OPTIONS=-agentlib:jdwp=transport=dt_socket,server=y,suspend=n,address=5005\""
    cat <<EOF >/tmp/nexusiq.service || return $?
[Unit]
Description=nexus iq service
After=network-online.target

[Service]
${_env}
Type=forking
LimitNOFILE=${_num_of_files}
ExecStart=${_app_dir%/}/nexus-iq-server.sh start
ExecStop=${_app_dir%/}/nexus-iq-server.sh stop
User=${_usr}
Restart=on-abort
TimeoutSec=600

[Install]
WantedBy=multi-user.target
EOF
    sudo cp -f -v /tmp/nexusiq.service ${_svc_file} || return $?
    sudo chmod a+x ${_svc_file}
    sudo systemctl daemon-reload || return $?
    sudo systemctl enable nexusiq.service
    _log "INFO" "Service configured. If Nexus is currently running, please stop, then 'systemctl start nexusiq'"
    _log "INFO" "Please modify ${_app_dir%/}/nexus-iq-server.sh for your environment."
    # NOTE: for troubleshooting 'systemctl cat nexusiq' and 'journalctl -u nexusiq --no-pager -n 200'
}

#JAVA_TOOL_OPTIONS="-agentlib:jdwp=transport=dt_socket,server=y,suspend=y,address=5007" f_cli
#_IQ_CLI_OPT="-D containerScannerMode=sonatype" _IQ_CLI_VER="2.7.0-01" f_cli "container:sonatype/nexus-iq-server:1.198.0-alpine"
#_IQ_CLI_OPT="-D containerScannerMode=sonatype" _IQ_CLI_VER="2.8.4-01" f_cli "container:https://registry.hub.docker.com/library/alpine:3.4"
#_IQ_CLI_VER="2.16.1-01" f_cli "container:amazoncorretto:25-al2023-headless"
function f_cli() {
    local __doc__="Start IQ CLI https://help.sonatype.com/integrations/nexus-iq-cli#NexusIQCLI-Parameters"
    local _path="${1:-"./"}"
    # overwrite-able global variables
    local _iq_app_id="${2:-${_IQ_APP_ID:-"sandbox-application"}}" # f_api_create_app to create
    local _iq_stage="${3:-${_IQ_STAGE:-"build"}}"                 #develop|build|stage-release|release|operate
    local _iq_url="${4:-${_IQ_URL}}"
    local _iq_cli_ver="${5:-${_IQ_CLI_VER}}"    # 2.13.0-01
    local _iq_cli_opt="${6:-${_IQ_CLI_OPT}}" # -D containerScannerMode=sonatype -D fileIncludes="**/package-lock.json"
    local _iq_cred="${7:-${_IQ_CRED:-"${_ADMIN_USER}:${_ADMIN_PWD}"}}"
    local _iq_org="${8-"${_IQ_ORG}"}"
    local _simple_scan="${_SIMPLE_SCAN:-"N"}" # Y: simple, N: full
    local _use_docker="${_USE_DOCKER}"

    _iq_url="$(_get_iq_url "${_iq_url}")" || return $?
    if [ -z "${_iq_cli_ver}" ]; then
        _iq_cli_ver="$(curl -m3 -sf "${_iq_url%/}/rest/product/version" | python -c "import sys,json;a=json.loads(sys.stdin.read());print(a['version'])" 2>/dev/null)"
        if [ -z "${_iq_cli_ver}" ]; then
            _log "WARN" "Failed to get the IQ CLI version from ${_iq_url%/}/rest/product/version. Using another IQ URL to get the version ..."
            _iq_url="$(_get_iq_url)" || return $?
            _iq_cli_ver="$(curl -m3 -sf "${_iq_url%/}/rest/product/version" | python -c "import sys,json;a=json.loads(sys.stdin.read());print(a['version'])" 2>/dev/null)"
        fi
    fi
    local _java="java"
    if [[ "${_iq_cli_ver}" =~ ^1\.1[89] ]] && [ -n "${JAVA_HOME_17}" ]; then
        _java="${JAVA_HOME_17%/}/bin/java"
    fi

    if [[ ! "${_use_docker}" =~ ^[yY] ]]; then
        local _iq_cli_jar="${_IQ_CLI_JAR:-"$HOME/.nexus_executable_cache/nexus-iq-cli-${_iq_cli_ver}.jar"}"
        if [ ! -s "${_iq_cli_jar}" ]; then
            #local _tmp_iq_cli_jar="$(find ${_WORK_DIR%/}/sonatype -name 'nexus-iq-cli*.jar' 2>/dev/null | sort -r | head -n1)"
            local _cli_dir="$(dirname "${_iq_cli_jar}")"
            [ ! -d "${_cli_dir}" ] && mkdir -p "${_cli_dir}"
            local _get_latest=true
            if [[ "${_iq_cli_ver}" =~ ^1\.1([0-7]|8[0-5]) ]]; then
                if [ ! -s "$HOME/.nexus_executable_cache/nexus-iq-server-${_iq_cli_ver}-bundle.tar.gz" ] || ! tar -xvf $HOME/.nexus_executable_cache/nexus-iq-server-${_iq_cli_ver}-bundle.tar.gz -C "${_cli_dir}" nexus-iq-cli-${_iq_cli_ver}.jar; then
                    if curl -f -L "https://download.sonatype.com/clm/scanner/nexus-iq-cli-${_iq_cli_ver}.jar" -o "${_iq_cli_jar}"; then
                        _get_latest=false
                    fi
                fi
            fi

            if ${_get_latest}; then
                #local _cli_filename="$(curl -s -I -L "https://download.sonatype.com/clm/scanner/latest.jar" | grep -o "nexus-iq-cli-.*\.jar")"
                # The above no longer works because of the download.sonatype.com side change, and it doesn't return 'Last-Modified'...
                local _content_length="$(curl -s -I -L "https://download.sonatype.com/clm/scanner/latest.jar" | grep -i "Content-Length" | awk '{print $2}' | tr -d '\r')"
                _iq_cli_jar="$HOME/.nexus_executable_cache/latest.jar"
                # If _iq_cli_jar size is same as the content-length and newer than 40 days, no need to download. NOTE: can't use `stat` as it doesn't work on Mac
                if [ -s "${_iq_cli_jar}" ] && [ "$(ls -l "${_iq_cli_jar}" | awk '{print $5}')" == "${_content_length}" ] && [ -n "$(find "${_iq_cli_jar}" -mtime -40)" ]; then
                    _log "INFO" "Using ${_iq_cli_jar} as it is newer than 40 days and same size (${_content_length}) as the latest.jar"
                else
                    curl -f -L "https://download.sonatype.com/clm/scanner/latest.jar" -o "${_iq_cli_jar}" || return $?
                    jar -xf "${_iq_cli_jar}" META-INF/MANIFEST.MF || return $?
                    _iq_cli_ver="$(grep -i "Implementation-Version" META-INF/MANIFEST.MF | awk '{print $2}' | tr -d '\r')"
                    cp -v "${_iq_cli_jar}" "${_cli_dir%/}/nexus-iq-cli-${_iq_cli_ver}.jar"
                    #_iq_cli_jar="${_cli_dir%/}/nexus-iq-cli-${_iq_cli_ver}.jar"
                    rm -rf META-INF/MANIFEST.MF
                fi
            fi
        fi
    fi

    local _cmd="${_java} -jar ${_iq_cli_jar}"
    if [[ "${_use_docker}" =~ ^[yY] ]]; then
        if [[ ! "${_iq_cli_ver}" =~ ^1\.1([0-7]|8[0-5]) ]]; then
            # Older than 186, cli uses different version number so just using latest for now
            _iq_cli_ver="latest"
        fi
        # TODO: need to add -v some_dir:/target, and also SSLHandshakeException: PKIX path building failed
        _cmd="docker run --name nexus-iq-cli_${_iq_cli_ver} sonatype/nexus-iq-cli:${_iq_cli_ver} /sonatype/evaluate"
    fi
    _cmd="${_cmd} -s ${_iq_url} -a \"${_iq_cred}\" -i ${_iq_app_id} -t ${_iq_stage} ${_iq_cli_opt}"
    if [[ -n "${_iq_org}" ]]; then
        local _org_int_id="$(_curl "${_IQ_URL%/}/api/v2/organizations" --get --data-urlencode "organizationName=${_iq_org}" | JSON_SEARCH_KEY="organizations.id" _sortjson)"
        _cmd="${_cmd} -O \"${_org_int_id}\""
    fi
    # NOTE: -X/--debug outputs to STDOUT
    #       Mac uses "TMPDIR" (and can't change), which is like java.io.tmpdir = /var/folders/ct/cc2rqp055svfq_cfsbvqpd1w0000gn/T/ + nexus-iq
    #       Newer IQ CLI removes scan-6947340794864341803.xml.gz (if no -k), so no point of changing the tmpdir...
    #       '-D includeSha256=true' is for BFS
    if [[ ! "${_simple_scan}" =~ ^[yY] ]]; then
        _cmd="${_cmd} -D includeSha256=true -r ./iq_result.json -k -X"
    fi
    echo "[$(date +'%Y-%m-%d %H:%M:%S')] Executing: ${_cmd} ${_path} | tee ./iq_cli.out" >&2
    eval "${_cmd} ${_path} | tee ./iq_cli.out"
    local _rc=$?
    echo "[$(date +'%Y-%m-%d %H:%M:%S')] Completed (${_rc})." >&2
    if [[ "${_simple_scan}" =~ ^[yY] ]]; then
        return ${_rc}
    fi
    local _scanId="$(rg -m1 '"reportDataUrl"\s*:\s*".+/([0-9a-f]{32})/.*"' -o -r '$1' ./iq_result.json)"
    if [ -n "${_scanId}" ]; then
        _cmd="curl -sf -u \"${_iq_cred}\" ${_iq_url%/}/api/v2/applications/${_iq_app_id}/reports/${_scanId}/raw | python -m json.tool > ./iq_raw.json"
        echo "[$(date +'%Y-%m-%d %H:%M:%S')] Executing: ${_cmd}" >&2
        eval "${_cmd}"
    fi
}

#JAVA_HOME="${JAVA_HOME_21}" f_mvn
function f_mvn() {
    local __doc__="Start mvn with IQ plugin https://help.sonatype.com/en/sonatype-clm-for-maven.html"
    # overwrite-able global variables
    local _iq_app_id="${1:-${_IQ_APP_ID:-"sandbox-application"}}"
    local _iq_stage="${2:-${_IQ_STAGE:-"build"}}" #develop|build|stage-release|release|operate
    local _iq_url="${3:-${_IQ_URL}}"
    local _file="${4:-"."}"
    local _mvn_opts="${5:-"${_MVN_OPTS:-"-X"}"}" # -s ~/IdeaProjects/m2_settings.xml   No -U
    #local _iq_tmp="${_IQ_TMP:-"./iq-tmp"}" # does not generate anything

    local _iq_mvn_ver="${_IQ_MVN_VER}" # empty = latest
    [ -n "${_iq_mvn_ver}" ] && _iq_mvn_ver=":${_iq_mvn_ver}"
    _iq_url="$(_get_iq_url "${_iq_url}")" || return $?

    #clm-maven-plugin:2.30.2-01:index | com.sonatype.clm:clm-maven-plugin:index to generate module.xml file
    if [ ! -d /tmp/iq_mvn_local_repo ]; then
        mkdir -v -p /tmp/iq_mvn_local_repo || return $?
    fi
    # -Bpackage (?) -f ${_file:-"./pom.xml"} -Dmaven.repo.local=./iq_mvn_local_repo
    local _cmd="mvn com.sonatype.clm:clm-maven-plugin${_iq_mvn_ver}:evaluate -Dclm.serverUrl=${_iq_url} -Dclm.applicationId=${_iq_app_id} -Dclm.stage=${_iq_stage} -Dclm.username=admin -Dclm.password=admin123 -Dclm.resultFile=iq_result.json -Dclm.scan.dirExcludes=\"**/BOOT-INF/lib/**\" ${_mvn_opts}"
    _log "INFO" "Executing: ${_cmd}"
    eval "${_cmd}"
    _log "INFO" "Completed."
}

## Utility functions
function _curl() {
    curl -sSf -u "${_IQ_CRED:-"${_ADMIN_USER}:${_ADMIN_PWD}"}" "$@"
    local _rc=$?
    # Just to make sure the stdout ends with a new line
    printf "\n"
    return ${_rc}
}

function _gen_dummy_jar() {
    local _filepath="${1:-"${_TMP%/}/dummy.jar"}"
    if [ ! -s "${_filepath}" ]; then
        if type jar &>/dev/null; then
            echo "test at $(date +'%Y-%m-%d %H:%M:%S')" >dummy.txt
            jar -cvf ${_filepath} dummy.txt || return $?
        else
            curl -o "${_filepath}" "https://repo1.maven.org/maven2/org/sonatype/goodies/goodies-i18n/2.3.4/goodies-i18n-2.3.4.jar" || return $?
        fi
    fi
}

function _apiS() {
    local _path="${1}"
    local _data="${2}"
    local _method="${3}"
    local _iq_url="${4:-"${_IQ_URL%/}"}"
    local _c="${_TMP%/}/.nxiq_c_$$"
    find ${_TMP%/}/ -type f -name .nxiq_c_$$ -mmin +10 -delete 2>/dev/null
    if [ ! -s "${_c}" ]; then
        _curl -b ${_c} -c ${_c} -o /dev/null "${_iq_url%/}/rest/user/session" || return $?
    fi
    [ -n "${_data}" ] && [ -z "${_method}" ] && _method="POST"
    [ -z "${_method}" ] && _method="GET"
    local _cmd="curl -sSf -u '${_ADMIN_USER}:${_ADMIN_PWD}' -b ${_c} -c ${_c} -H 'X-CSRF-TOKEN: $(_sed -nr 's/.+\sCLM-CSRF-TOKEN\s+([0-9a-f]+)/\1/p' ${_c})' '${_iq_url%/}${_path}' -X ${_method}"
    local _stdout_when_err=""
    if [ "${_data:0:5}" == "file=" ]; then
        _cmd="${_cmd} -F ${_data}"
    elif [ -s "${_data}" ]; then
        _cmd="${_cmd} -d @${_data}"
    elif [ -n "${_data}" ] && [ "${_data:0:1}" != "{" ]; then
        _cmd="${_cmd} -H 'Content-Type: text/plain' -d ${_data}" # TODO: should use quotes?
    elif [ -n "${_data}" ]; then
        _cmd="${_cmd} -H 'Content-Type: application/json' --data-raw '${_data}'"
    fi
    printf "%s\n" "$(eval "${_cmd}")"
}

# In case _IQ_URL is not specified, check my test servers
function _get_iq_url() {
    local _iq_url="${1-${_IQ_URL}}"
    if [ -n "${_iq_url%/}" ]; then
        if [[ ! "${_iq_url}" =~ ^https?://.+ ]]; then
            if [[ ! "${_iq_url}" =~ .+:[0-9]+ ]]; then # Provided hostname only
                _iq_url="http://${_iq_url%/}:8070/"
            else
                _iq_url="http://${_iq_url%/}/"
            fi
        fi
        if curl -m1 -f -s -I "${_iq_url%/}/" &>/dev/null; then
            echo "# Using \"${_url}\" as IQ URL" >&2
            echo "${_iq_url%/}/"
            return
        fi
    fi
    # if curl is failing, silently replacing with
    echo "${_IQ_TEST_URLS}" | sed "s/ /\n/g" | while read -r _url; do
        if [ "${_iq_url%/}" != "${_url%/}" ] && curl -m1 -f -s -I "${_url%/}/" &>/dev/null; then
            echo "# Using \"${_url}\" as IQ URL" >&2
            echo "${_url%/}/"
            # 'return' from while just exit from the loop?
            break
        fi
    done
    return
}

### Main #######################################################################################################
main() {
    # Clear the log file if not empty
    [ -s "${_LOG_FILE_PATH}" ] && gzip -S "_$(date +'%Y%m%d%H%M%S').gz" "${_LOG_FILE_PATH}" &>/dev/null
    [ -n "${_LOG_FILE_PATH}" ] && touch ${_LOG_FILE_PATH} && chmod a+w ${_LOG_FILE_PATH}
    # Just in case, creating the work directory
    [ -n "${_WORK_DIR}" ] && [ ! -d "${_WORK_DIR}/sonatype" ] && mkdir -p -m 777 ${_WORK_DIR}/sonatype

    # Checking requirements (so far only a few commands)
    if [ "$(uname)" = "Darwin" ]; then
        if which gsed &>/dev/null && which ggrep &>/dev/null; then
            _log "DEBUG" "gsed and ggrep are available."
        else
            _log "ERROR" "gsed and ggrep are required (brew install gnu-sed ggrep)"
            return 1
        fi
    fi

    if ! ${_AUTO}; then
        _log "DEBUG" "_check_update $BASH_SOURCE with force:N"
        _check_update "$BASH_SOURCE" "" "N"
    fi

    # If _RESP_FILE is populated by -r xxxxx.resp, load it
    if [ -s "${_RESP_FILE}" ]; then
        _load_resp "${_RESP_FILE}"
    elif ! ${_AUTO}; then
        _ask "Would you like to load your response file?" "N" "" "N" "N"
        _isYes && _load_resp
    fi
    # Command line arguments are stronger than response file
    [ -n "${_REPO_FORMATS_FROM_ARGS}" ] && r_REPO_FORMATS="${_REPO_FORMATS_FROM_ARGS}"
    [ -n "${_NEXUS_VERSION_FROM_ARGS}" ] && r_NEXUS_VERSION="${_NEXUS_VERSION_FROM_ARGS}"
    [ -n "${_NEXUS_DBNAME_FROM_ARGS}" ] && r_NEXUS_DBNAME="${_NEXUS_DBNAME_FROM_ARGS}"

    if ! ${_AUTO}; then
        interview
        _ask "Interview completed. Would like you like to start configuring?" "Y" "" "N" "N"
        if ! _isYes; then
            echo 'Bye!'
            return
        fi
    fi

    if _isYes "${r_NEXUS_INSTALL}"; then
        #echo "NOTE: If 'password' is asked, please type 'sudo' password." >&2
        echo "Starting IQ installation..." >&2
        _NEXUS_START="Y" f_install_iq || return $?
    fi
    if [ -z "${r_IQ_URL:-"${_IQ_URL}"}" ] || ! _wait_url "${r_IQ_URL:-"${_IQ_URL}"}"; then
        _log "ERROR" "${r_IQ_URL:-"${_IQ_URL}"} is unreachable"
        return 1
    fi

    _log "INFO" "Setup completed. (log:${_LOG_FILE_PATH})"
}

if [ "$0" = "$BASH_SOURCE" ]; then
    if [[ "$1" == "-h" ]] || [[ "$1" == "--help" ]] || [[ "$1" == "help" ]]; then
        if [[ "$2" =~ ^f_ ]] && type _help &>/dev/null; then
            _help "$2" | less
        elif [ "$2" == "list" ] && type _list &>/dev/null; then
            _list | less
        else
            usage | less
        fi
        exit 0
    fi

    # parsing command options (help is handled before calling 'main')
    _REPO_FORMATS_FROM_ARGS=""
    _NEXUS_VERSION_FROM_ARGS=""
    _NEXUS_DBNAME_FROM_ARGS=""
    while getopts "ADf:r:v:d:" opts; do
        case $opts in
        A)
            _AUTO=true
            ;;
        D)
            _DEBUG=true
            ;;
        r)
            _RESP_FILE="$OPTARG"
            ;;
        f)
            _REPO_FORMATS_FROM_ARGS="$OPTARG"
            ;;
        v)
            _NEXUS_VERSION_FROM_ARGS="$OPTARG"
            ;;
        d)
            _NEXUS_DBNAME_FROM_ARGS="$OPTARG"
            ;;
        *)
            echo "Unsupported command line argument: $opts"
            exit 1
            ;;
        esac
    done

    main
fi
