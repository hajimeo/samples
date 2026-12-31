#_import() { curl -sf --compressed "https://raw.githubusercontent.com/hajimeo/samples/master/$1" -o /tmp/_i;. /tmp/_i; }
#_import "runcom/nexus_alias.sh"

if [ -z "${_WORK_DIR%/}" ]; then
    if [ "`uname`" = "Darwin" ]; then
        # dovker -v does not work with symlink
        _WORK_DIR="$HOME/share"
    else
        _WORK_DIR="/var/tmp/share"
    fi
fi


# For identifying elasticsearch directory name (hash id) from a repository name
alias esIndexName='python3 -c "import sys,hashlib; print(hashlib.sha1(sys.argv[1].encode(\"utf-16-le\")).hexdigest())"'
# Covert specs.4.8.gz to string
function rubySpecs2str() {
    local _specs="${1:-"./specs.4.8.gz"}"
    ruby -rpp -e "pp Marshal.load(Gem::Util.gunzip(File.read(\"${_specs}\")))"
}
function rubyRz2str() {
    local _pkg_ver_rz="${1}"    # https://rubygems.org/quick/Marshal.4.8/nexus-1.4.0.gemspec.rz
    #ruby -rpp -e "p Marshal.load(Zlib::Inflate.new.inflate(File.open(\"${_pkg_ver_rz}\").read))"
    ruby -rpp -e "p Marshal.load(Gem::Util.inflate(File.read(\"${_pkg_ver_rz}\")))"
}
# Cocoapods buildNxrmSpecFilePath
function specFilePath() {
    local _name="$1"
    local _ver="$2"
    python3 -c "import hashlib
n=\"${_name}\";v=\"${_ver}\"
md5=hashlib.md5()
md5.update(n.encode('utf-8'))
h=md5.hexdigest()
print(\"Specs/%s/%s/%s/%s/%s/%s.podspec.json\" % (h[0],h[1],h[2],n,v,n))"
}

_ORIG_JAVA_HOME=""
function _java_home() {
    local _prod_ver="${1}"
    local _is_java8=false
    local _is_java11=false
    local _is_java17=false
    local _is_java21=false
    local _is_java25=false
    local _is_java_bundled=false
    if [[ "${_prod_ver}" =~ 3\.(8[6-9]\.|9[0-9]\.).+ ]]; then
        _is_java21=true
        _is_java_bundled=true
    elif [[ "${_prod_ver}" =~ 3\.(7[1-9]\.|8[0-6]\.).+ ]]; then
        _is_java17=true
    elif [[ "${_prod_ver}" =~ 3\.70.+ ]]; then
        _is_java8=true
    elif [[ "${_prod_ver}" =~ 1\.2[1-9][0-9]\. ]]; then  # For IQ v21x+
        _is_java25=true
    elif [[ "${_prod_ver}" =~ 1\.20[4-9]\. ]]; then  # For IQ v204+
        _is_java25=true
    elif [[ "${_prod_ver}" =~ 1\.20[0-3]\. ]]; then  # For IQ v200+
        _is_java17=true # should be java 21?
    elif [[ "${_prod_ver}" =~ 1\.1[89][0-9]\. ]]; then  # For IQ
        _is_java17=true
    fi
    if ${_is_java25}; then
        if [ -d "${JAVA_HOME_25}" ]; then
            _ORIG_JAVA_HOME="${JAVA_HOME}"
            export JAVA_HOME="${JAVA_HOME_25}" #NEXUSTOOLS_JAVA_HOME="${JAVA_HOME_25}"
            export INSTALL4J_JAVA_HOME="${JAVA_HOME_25}"
            export INSTALL4J_JAVA_HOME_OVERRIDE="${JAVA_HOME_25}"
            export APP_JAVA_HOME="${JAVA_HOME_25}"
            echo "# export JAVA_HOME=\"${JAVA_HOME_25}\""
        else
            echo "# WARN: Make sure JAVA_HOME is set to Java 25"; sleep 3
        fi
    elif ${_is_java21}; then
        if ${_is_java_bundled}; then
            echo "# Java 21 is bundled with Nexus 3.86+ (no need to set JAVA_HOME or any environment variable)"
        elif [ -d "${JAVA_HOME_21}" ]; then
            _ORIG_JAVA_HOME="${JAVA_HOME}"
            export JAVA_HOME="${JAVA_HOME_21}" #NEXUSTOOLS_JAVA_HOME="${JAVA_HOME_21}"
            export INSTALL4J_JAVA_HOME="${JAVA_HOME_21}"
            export INSTALL4J_JAVA_HOME_OVERRIDE="${JAVA_HOME_21}"
            export APP_JAVA_HOME="${JAVA_HOME_21}"
            echo "# export JAVA_HOME=\"${JAVA_HOME_21}\""
        else
            echo "# WARN: Make sure JAVA_HOME is set to Java 21"; sleep 3
        fi
    elif ${_is_java17}; then
        if [ -d "${JAVA_HOME_17}" ]; then
            _ORIG_JAVA_HOME="${JAVA_HOME}"
            export JAVA_HOME="${JAVA_HOME_17}" #NEXUSTOOLS_JAVA_HOME="${JAVA_HOME_17}"
            export INSTALL4J_JAVA_HOME="${JAVA_HOME_17}"
            export INSTALL4J_JAVA_HOME_OVERRIDE="${JAVA_HOME_17}"
            export APP_JAVA_HOME="${JAVA_HOME_17}"
            echo "# export JAVA_HOME=\"${JAVA_HOME_17}\""
        else
            echo "# WARN: Make sure JAVA_HOME is set to Java 17"; sleep 3
        fi
    elif ${_is_java11}; then
        if [ -d "${JAVA_HOME_11}" ]; then
            _ORIG_JAVA_HOME="${JAVA_HOME}"
            export JAVA_HOME="${JAVA_HOME_11}" #NEXUSTOOLS_JAVA_HOME="${JAVA_HOME_11}"
            export INSTALL4J_JAVA_HOME="${JAVA_HOME_11}"
            export INSTALL4J_JAVA_HOME_OVERRIDE="${JAVA_HOME_11}"
            export APP_JAVA_HOME="${JAVA_HOME_11}"
            echo "# export JAVA_HOME=\"${JAVA_HOME_11}\""
        else
            echo "# WARN: Make sure JAVA_HOME is set to Java 11"; sleep 3
        fi
    elif ${_is_java8}; then
        if [ -d "${JAVA_HOME_8}" ]; then
            _ORIG_JAVA_HOME="${JAVA_HOME}"
            export JAVA_HOME="${JAVA_HOME_8}" #NEXUSTOOLS_JAVA_HOME="${JAVA_HOME_8}"
            export INSTALL4J_JAVA_HOME="${JAVA_HOME_8}"
            export INSTALL4J_JAVA_HOME_OVERRIDE="${JAVA_HOME_8}"
            export APP_JAVA_HOME="${JAVA_HOME_8}"
            echo "# export JAVA_HOME=\"${JAVA_HOME_8}\""
        else
            echo "# WARN: Make sure JAVA_HOME is set to Java 8"; sleep 3
        fi
    elif [ -n "${_ORIG_JAVA_HOME}" ]; then
        export JAVA_HOME="${_ORIG_JAVA_HOME}"
        #export INSTALL4J_JAVA_HOME="${_ORIG_JAVA_HOME}"
        echo "# export JAVA_HOME=\"${_ORIG_JAVA_HOME}\" (original)"
    elif [ -n "${JAVA_HOME_8}" ]; then
        export JAVA_HOME="${JAVA_HOME_8}"
        export INSTALL4J_JAVA_HOME="${JAVA_HOME_8}"
        # Actually this should be APP_JAVA_HOME, but small letters work with older versions
        export app_java_home="${JAVA_HOME_8}"
        echo "# export JAVA_HOME=\"${JAVA_HOME_8}\""
    fi
}
function _get_rm_url() {
    local _rm_url="${1:-${_NEXUS_URL}}"
    if [ -z "${_rm_url}" ]; then
        for _url in "http://localhost:8081/" "https://nxrm3helmha-k8s.standalone.localdomain/" "https://nxrm3helmha-k8s.standalone.localdomain/" "http://dh1:8081/"; do
            if curl -m1 -f -s -I "${_url%/}/" &>/dev/null; then
                echo "${_url%/}/"
                _NEXUS_URL="${_url%/}/"
                return
            fi
        done
        return 1
    fi
    if [[ ! "${_rm_url}" =~ ^https?://.+ ]]; then
        if [[ ! "${_rm_url}" =~ .+:[0-9]+ ]]; then   # Provided hostname only
            _rm_url="http://${_rm_url%/}:8081/"
        else
            _rm_url="http://${_rm_url%/}/"
        fi
    fi
    echo "${_rm_url}"
    _NEXUS_URL="${_rm_url%/}/"
}
if type _get_iq_url &>/dev/null; then
    function _get_iq_url() {
        if [ -s "$HOME/IdeaProjects/samples/bash/setup_nexus_iq.sh" ]; then
            source "$HOME/IdeaProjects/samples/bash/setup_nexus_iq.sh" || return $?
            _get_iq_url "$@"
        fi
    }
fi

# export JAVA_HOME=$JAVA_HOME_17
#
# To start Nexus with customer's database, _CUSTOM_DNS will use the dummy DNS server and also update the DB.
#   _LOG_LEVEL="DEBUG" _NO_RM3_START_SQLS="Y" _CUSTOM_DNS="$(hostname -f)" nxrmStart
#   TODO: _LOG_LEVEL does not work properly with 3.94, only during startup.
#   TODO: If the blob store uses absolute path, need to change the path
#   TODO: Update the notification emai in the tasks (and something else?)
alias rmStart="nxrmStart"
function nxrmStart() {
    local _base_dir="${1:-"."}"
    # Adding monitor and heap=sites (and cpu=times) make the process too slow
    # -Xrunhprof:cpu=samples,interval=30,thread=y,cutoff=0.005,file=/tmp/cpu_samples_$$.hprof
    # -Xrunhprof:cpu=times,interval=30,thread=y,monitor=y,cutoff=0.001,doe=n,file=/tmp/cpu_samples_$$.hprof
    # -Xrunhprof:heap=sites,format=b,file=${_base_dir%/}/heap_sites_$$.hprof
    # only 'root.level' is changeable with _ROOT_LEVEL
    # Debugger port for NXRM2 is 5004
    local _java_opts="${2}"
    local _port="${3-"${_NXRM3_INSTALL_PORT}"}"
    local _mode="${4}" # if NXRM2, not 'run' but 'console'
    #local _java_opts=${@:2}
    _base_dir="$(realpath "${_base_dir}")"
    local _debug_port=5005
    local _debug_port_2nd=$((_debug_port+100))
    # If the debug port is NOT in use (can't check with curl as not http/https)
    if lsof -nPi:${_debug_port} | grep -q -w ":${_debug_port}"; then    # Mac's lsof doesn't work with -sTCP:LISTEN
        if lsof -ti:${_debug_port_2nd} | grep -q -w ":${_debug_port_2nd}"; then
            echo "WARN: Debug port ${_debug_port} and ${_debug_port_2nd} are in use, so not enabling debug mode"; sleep 3;
        else
            echo "WARN: Debug port ${_debug_port} is in use, so using ${_debug_port_2nd} instead"; sleep 3;
            _debug_port=${_debug_port_2nd}
        fi
    fi
    # TODO: Java 8 does not accept `address=*:`
    local _debug_opts="-Xrunjdwp:transport=dt_socket,server=y,address=*:${_debug_port},suspend=${_SUSPEND:-"n"}"
    if [ -n "${_java_opts}" ]; then
        _java_opts="${_java_opts} ${_debug_opts}"
    else
        _java_opts="${_debug_opts}"
    fi

    #_java_opts="${_java_opts} -XX:+PrintGCDetails -XX:+PrintGCDateStamps -XX:+PrintGCCause -XX:+PrintClassHistogramAfterFullGC -XX:+UseGCLogFileRotation -XX:NumberOfGCLogFiles=10 -XX:GCLogFileSize=100M -Xloggc:/tmp/rm-gc_%p_%t.log"
    if [ -n "${_CUSTOM_DNS}" ]; then
        _java_opts="${_java_opts} -Dsun.net.spi.nameservice.nameservers=${_CUSTOM_DNS} -Dsun.net.spi.nameservice.provider.1=dns,sun"
    fi
    local _log_level="${_LOG_LEVEL:-"${_ROOT_LEVEL}"}"
    if [ -n "${_log_level}" ]; then
        # Another way if PostgresSQL is 'INSERT INTO logging_overrides values (1, 'ROOT', 'DEBUG');'
        #  Some 3.8x version broke this root.level but logging.level.root still works
        _java_opts="${_java_opts} -Droot.level=${_log_level} -Dlogging.level.root=${_log_level} "
    fi

    local _nexus_file="${_base_dir%/}/nexus/bin/nexus"
    [ -s "${_nexus_file}" ] || _nexus_file="$(find ${_base_dir%/} -maxdepth 4 -path '*/bin/*' -type f -name 'nexus' 2>/dev/null | sort -V | tail -n1)"
    local _nexus_vmopt="$(find ${_base_dir%/} -maxdepth 4 -path '*/bin/*' -type f -name 'nexus.vmoptions' 2>/dev/null | sort -V | tail -n1)"
    local _sonatype_work="$(find ${_base_dir%/} -maxdepth 4 -path '*/sonatype-work/*' -type d \( -name 'nexus3' -o -name 'nexus2' -o -name 'nexus' -o -name 'nexus' \) 2>/dev/null | grep -v -w elasticsearch | sort -V | tail -n1)"
    if [ -z "${_sonatype_work%/}" ]; then
        echo "This function requires sonatype-work/{nexus|nexus3}"
        return 1
    fi
    local _nexus_ver="$(basename "$(dirname "$(dirname "$(realpath "${_nexus_file}")")")")"
    echo "Starting Nexus \"${_nexus_ver}\" ..."; sleep 1;

    local _jetty_https="$(find ${_base_dir%/} -maxdepth 4 -path '*/etc/*' -type f -name 'jetty-https.xml' 2>/dev/null | sort -V | tail -n1)"
    local _karaf_conf="$(find . -maxdepth 4 -type f -name 'config.properties' -path '*/etc/karaf/*' | head -n1)"
    if [ -n "${_karaf_conf}" ] && ! grep -q 'org.openjdk.btrace' ${_karaf_conf}; then
        # TODO: not sure if "-i ''" or "-i''"
        sed -i '' '/^org.osgi.framework.bootdelegation = /a \
        org.openjdk.btrace.*, \\
    ' ${_karaf_conf}
    fi
    local _cfg_file="${_sonatype_work%/}/etc/nexus.properties"
    if [ -n "${_nexus_vmopt}" ]; then   # This means NXRM3
        # To avoid 'Caused by: java.lang.IllegalStateException: Insufficient configured threads' https://support.sonatype.com/hc/en-us/articles/360000744687-Understanding-Eclipse-Jetty-9-4-Thread-Allocation#ReservedThreadExecutor
        # Append only when not set (if commented, not adding)
        grep -qE -- '^\s*#?-XX:ActiveProcessorCount=' "${_nexus_vmopt}" || echo "-XX:ActiveProcessorCount=2" >> "${_nexus_vmopt}"

        #nexus.licenseFile=/var/tmp/share/sonatype/sonatype-*.lic
        if [ ! -d "${_sonatype_work%/}/etc" ]; then
            mkdir -p "${_sonatype_work%/}/etc"
        fi
        if [ -n "${_cfg_file}" ]; then
            _updateNexusProps "${_cfg_file}" "${_port}" || return $?
        fi
        [ -z "${_mode}" ] && _mode="run"
        if [ -n "${_jetty_https}" ] && [[ "${_nexus_ver}" =~ nexus-3\.26\.+ ]]; then
            # @see: https://issues.sonatype.org/browse/NEXUS-24867
            sed -i.bak 's@class="org.eclipse.jetty.util.ssl.SslContextFactory"@class="org.eclipse.jetty.util.ssl.SslContextFactory$Server"@g' ${_jetty_https}
        fi
        if [[ "${_nexus_ver}" =~ nexus-3\.[23] ]]; then
            # https://issues.sonatype.org/browse/NEXUS-29730 java.lang.NoClassDefFoundError: com/sun/jna/Platform
            _nexus29730 "${_base_dir%/}"
        fi
    else    # if NXRM2
        [ -z "${_mode}" ] && _mode="console"
        # jvm 1    | Caused by: java.lang.ClassNotFoundException: org.eclipse.tycho.nexus.internal.plugin.UnzipRepository
        #https://repo1.maven.org/maven2/org/eclipse/tycho/nexus/unzip-repository-plugin/0.14.0/unzip-repository-plugin-0.14.0-bundle.zip
        echo "NOTE: May need to 'unzip -d ${_base_dir%/}/sonatype-work/nexus/plugin-repository $HOME/Downloads/unzip-repository-plugin-0.14.0-bundle.zip'"
        # jvm 1    | Caused by: java.lang.ClassNotFoundException: org.codehaus.janino.ScriptEvaluator
        #./sonatype-work/nexus/conf/logback-nexus.xml
        if [ -n "${_java_opts}" ]; then
            export JAVA_TOOL_OPTIONS="${_java_opts/address=5005,/address=5004,}" && _java_opts=""
        fi
    fi

    if [ -n "${_CUSTOM_DNS}" ]; then
        _java_opts="${_java_opts} -Dsun.net.spi.nameservice.nameservers=${_CUSTOM_DNS} -Dsun.net.spi.nameservice.provider.1=dns,sun"
        _java_opts="${_java_opts} -Dhttp.proxyHost=non-existing-hostname -Dhttp.proxyPort=8800 -Dhttp.nonProxyHosts=\"*.sonatype.com\""
    fi

    if [ -n "${_CUSTOM_DNS}" ] && [ -z "${_NO_RM3_START_SQLS}" ]; then
        local _console=""
        # TODO: may need to use h2-console_v200 for older versions?
        # TODO: no support for OrientDB
        if grep -q -w 'postgresql' "${_sonatype_work:-"."}/etc/fabric/nexus-store.properties" 2>/dev/null; then
            if ! type psql &>/dev/null; then
                echo "ERROR: psql not found in the path. Please create a symlink to h2-console"
                return 1
            fi
            source "${_sonatype_work:-"."}/etc/fabric/nexus-store.properties"
            if [[ "${jdbcUrl}" =~ jdbc:postgresql://([^:/]+):?([0-9]*)/([^\?]+) ]]; then
                _console="PGPASSWORD=${password} psql -h ${BASH_REMATCH[1]} -p ${BASH_REMATCH[2]} -U ${username} -d ${BASH_REMATCH[3]}"
                echo "*** Updating DB with '${_console}' ***"; sleep 3;
                _rm3StartSQLs_psql | eval "${_console}" || return $?
            fi
        elif grep -q -w 'h2' "${_sonatype_work:-"."}/etc/fabric/nexus-store.properties" 2>/dev/null && [ -s "${_sonatype_work:-"."}/db/nexus.mv.db" ]; then
            if ! type h2-console_v232 &>/dev/null; then   # TODO: should switch h2-console by nexus version?
                echo "ERROR: h2-console_v232 not found in the path. Please create a symlink to h2-console"
                return 1
            fi
            # To avoid this backup, touch ./sonatype-work/nexus3/db/nexus.mv.db.gz
            local _real_db="$(readlink -f "${_sonatype_work:-"."}/db/nexus.mv.db")"
            if [ ! -f "${_real_db}.gz" ]; then
                echo "No ${_real_db}.gz. Gzip-ing nexus.mv.db file ..."; sleep 2
                gzip -k "${_real_db}" || return $?
            else
                echo "WARN: Will update ${_sonatype_work:-"."}/db/nexus.mv.db without a new backup ....."; sleep 5;
            fi
            # TODO: this version needs to be changed based on nexus version?
            _console="h2-console_v232 ${_sonatype_work:-"."}/db/nexus.mv.db"
            echo "*** Updating DB with '${_console}' ***"; sleep 3;
            _rm3StartSQLs_h2 | eval "${_console}" || return $?
            # As H2 doesn't seem to have the option to replace JSON *field* value, need this extra step
            echo "SELECT name, CAST(attributes AS VARCHAR) as attr_txt FROM repository WHERE (((attributes).\"httpclient\").\"authentication\").\"password\" LIKE '%_';" | eval "${_console}" | rg '^"' > /tmp/rm3_h2_repo_pwd.out
            if [ -s /tmp/rm3_h2_repo_pwd.out ]; then
                rg '^"([^"]+)",\s*"(.+\\"password\\":\\")_\d+(\\".+)"' -o -r "UPDATE repository SET attributes = JSON'\$2\$3' WHERE name = '\$1';" /tmp/rm3_h2_repo_pwd.out | sed 's/\\"/"/g' | eval "${_console}"
            fi
        else
            echo "_CUSTOM_DNS is set but no fabric/nexus-store.properties or db/nexus.mv.db found"
            return 10
        fi

        if [ -z "${_console}" ]; then
            echo "no DB console (h2 or psql)"
            return 11
        fi
    fi

    if uname | grep -qiw "darwin"; then
        local _jdk="$(find . -maxdepth 2 -type d -name jdk 2>/dev/null | sort -V | tail -n1)"
        echo "# Checking if ${_jdk} has com.apple.quarantine attribute ..."
        #find ${_jdk%/} -exec ls -ld {} \; 2>/dev/null | grep -E "[x\-]@ " | awk '{printf $9; printf "\n"}' | xargs -I {} xattr -lv {} | grep "com.apple.quarantine"
        local _any_quarantined="$(find "${_jdk%/}" -exec xattr -p com.apple.quarantine {} + 2>/dev/null | head -n 1)"
        if [ -n "${_any_quarantined}" ]; then
            if xattr -dr com.apple.quarantine "${_jdk}"; then
                echo "# Found com.apple.quarantine attribute in ${_jdk}, un-quarantined."
            fi
        fi
    fi

    # For java options, latter values are used, so appending
    ulimit -n 65536 # To avoid 'Too many open files'
    # If Nexus 2, may need to add 'wrapper.java.additional.4=-XX:-MaxFDLimit' in wrapper.conf
    local _cmd="INSTALL4J_ADD_VM_PARAMS=\"-XX:-MaxFDLimit ${INSTALL4J_ADD_VM_PARAMS} ${_java_opts}\" ${_nexus_file} ${_mode}"
    # TODO: should update the nexus.rc file with `app_java_home` for Java 17 or Java 11
    _java_home "${_nexus_ver}"
    echo "# Executing: ${_cmd}"
    [ -n "${_CUSTOM_DNS}" ] && sleep 5
    eval "${_cmd}"
    local _rc=$?
    return ${_rc}
    # ulimit / Too many open files: https://help.sonatype.com/repomanager3/installation/system-requirements#SystemRequirements-MacOSX
}
function _rm3StartSQLs_h2() {
    # NOTE: Not fixing 'org.sonatype.nexus.crypto.internal.error.CipherException: Unable find secret for the specified token'
    # TODO: May need to reset 'admin' user, and also use below query (after modifying for H2/PostgreSQL/OrientDB)
    # TODO: org.h2.jdbc.JdbcSQLDataException: Data conversion error converting "{""file"":{""path"":""s3/"; SQL statement:
    # TODO: at least 3.83 does not work with `$shiro1$SHA-512$1024$NE+wqQq/TmjZMvfI7ENh/g==$V4yPw8T64UQ6GfJfxYq2hLsVrBY8D1v+bktfOxGdt4b/9BthpWPNUy/CBk6V9iA0nHpzYzJFWO8v/tZFtES8CA==`
    cat << 'EOF'
UPDATE BLOB_STORE_CONFIGURATION SET TYPE = 'File', ATTRIBUTES = (JSON'{"file":{"path":"s3/'||NAME||'"}}') where TYPE = 'S3';
UPDATE CAPABILITY_STORAGE_ITEM SET ENABLED = false WHERE TYPE IN ('firewall.audit', 'clm', 'webhook.repository', 'healthcheck', 'crowd');
UPDATE SECURITY_USER SET PASSWORD='$shiro1$SHA-512$1024$NE+wqQq/TmjZMvfI7ENh/g==$V4yPw8T64UQ6GfJfxYq2hLsVrBY8D1v+bktfOxGdt4b/9BthpWPNUy/CBk6V9iA0nHpzYzJFWO8v/tZFtES8CA==';
UPDATE SECURITY_USER SET STATUS = 'active' WHERE ID='admin';
DELETE FROM USER_ROLE_MAPPING WHERE USER_ID = 'admin';
INSERT INTO USER_ROLE_MAPPING (USER_ID, SOURCE, ROLES) VALUES ('admin', 'default', JSON'["nx-admin"]');
DELETE FROM nuget_asset WHERE path = '/index.json';  -- NEXUS-36090
TRUNCATE TABLE HTTP_CLIENT_CONFIGURATION;
INSERT INTO HTTP_CLIENT_CONFIGURATION (ID, PROXY) VALUES (1, JSON'{"http":{"enabled":true,"host":"localhost","port":28080,"authentication":null},"https":{"enabled":true,"host":"localhost","port":28080,"authentication":null},"nonProxyHosts":["*.sonatype.com"]}');
EOF
# To check repo passwords: SELECT (((attributes)."httpclient")."authentication")."password" FROM repository WHERE (((attributes)."httpclient")."authentication")."password" IS NOT NULL;
# To populate with an empty json: UPDATE repository SET attributes = JSON_OBJECT() WHERE name = 'dublin-thirdparty-public-repos';
# TODO: The last INSERT might be broken and causing `Error attempting to get column 'PROXY' from result set`
#UPDATE REALM_CONFIGURATION SET REALM_NAMES = '["NexusAuthenticatingRealm", "NexusAuthorizingRealm"]' FORMAT JSON where ID = 1;
}
function _rm3StartSQLs_psql() {
    #local _schema="${1:-"public"}" TODO: use schema
    # NOTE: Not fixing 'org.sonatype.nexus.crypto.internal.error.CipherException: Unable find secret for the specified token'
    # TODO: May need to reset 'admin' user, and also use below query (after modifying for H2/PostgreSQL/OrientDB)
    cat << 'EOF'
UPDATE blob_store_configuration SET type = 'File', attributes = ('{"file":{"path":"s3/'||name||'"}}')::jsonb where type = 'S3';
UPDATE capability_storage_item SET enabled = false WHERE type IN ('firewall.audit', 'clm', 'webhook.repository', 'healthcheck', 'crowd');
UPDATE security_user SET password='$shiro1$SHA-512$1024$NE+wqQq/TmjZMvfI7ENh/g==$V4yPw8T64UQ6GfJfxYq2hLsVrBY8D1v+bktfOxGdt4b/9BthpWPNUy/CBk6V9iA0nHpzYzJFWO8v/tZFtES8CA=='; -- WHERE id='admin'
UPDATE security_user SET status = 'active' WHERE id='admin';
DELETE FROM user_role_mapping WHERE user_id = 'admin';
INSERT INTO user_role_mapping (user_id, source, roles) VALUES ('admin', 'default', '["nx-admin"]'::jsonb);
DELETE FROM nuget_asset WHERE path = '/index.json'; -- NEXUS-36090
UPDATE repository SET attributes = jsonb_set(attributes, '{httpclient,authentication,password}','""'::jsonb) WHERE attributes->'httpclient'->'authentication'->>'password' is not null;
TRUNCATE TABLE http_client_configuration;
INSERT INTO http_client_configuration (id, proxy) VALUES (1, '{"http": {"host": "localhost", "port": 28080, "enabled": true, "authentication": null}, "https": {"host": "localhost", "port": 28080, "enabled": true, "authentication": null}, "nonProxyHosts": ["*.sonatype.com"]}');
EOF
#UPDATE realm_configuration SET realm_names = '["NexusAuthenticatingRealm", "NexusAuthorizingRealm"]'::jsonb where id = 1;
}

function _updateNexusProps() {
    local _cfg_file="$1"
    local _port="${2}"  # if empty, will try to find available port
    local _port_ssl="${3}"
    local _current_port="$(grep -E '^application-port=' "${_cfg_file}" | awk -F'=' '{print $2}')"
    local _current_port_ssl="$(grep -E '^application-port-ssl=' "${_cfg_file}" | awk -F'=' '{print $2}')"

    if [ -s "${_cfg_file}" ] && [ ! -f "${_cfg_file}.orig" ]; then
        cp -p "${_cfg_file}" "${_cfg_file}.orig"
    fi
    touch "${_cfg_file}" || return $?
    grep -qE '^#?nexus.security.randompassword' "${_cfg_file}" || echo "nexus.security.randompassword=false" >> "${_cfg_file}"
    grep -qE '^#?nexus.onboarding.enabled' "${_cfg_file}" || echo "nexus.onboarding.enabled=false" >> "${_cfg_file}"
    grep -qE '^#?nexus.scripts.allowCreation' "${_cfg_file}" || echo "nexus.scripts.allowCreation=true" >> "${_cfg_file}"
    grep -qE '^#?nexus.browse.component.tree.automaticRebuild' "${_cfg_file}" || echo "nexus.browse.component.tree.automaticRebuild=false" >> "${_cfg_file}"
    # NOTE: this would not work if elasticsearch directory is empty
    #       or if upgraded from older than 3.39 due to https://sonatype.atlassian.net/browse/NEXUS-31285
    grep -qE '^#?nexus.elasticsearch.autoRebuild' "${_cfg_file}" || echo "nexus.elasticsearch.autoRebuild=false" >> "${_cfg_file}"
    # The below is used by SearchUpdateTaskManager, which also checks `search_index_outdated` in {fmt}_content_repository's attributes column
    grep -qE '^#?nexus.search.updateIndexesOnStartup.enabled' "${_cfg_file}" || echo "nexus.search.updateIndexesOnStartup.enabled=false" >> "${_cfg_file}"
    grep -qE '^#?nexus.assetBlobCleanupTask.blobCreatedDelayMinute' "${_cfg_file}" || echo "nexus.assetBlobCleanupTask.blobCreatedDelayMinute=0" >> "${_cfg_file}"
    grep -qE '^#?nexus.blobstore.get.retryDelayMs' "${_cfg_file}" || echo "nexus.blobstore.get.retryDelayMs=1" >> "${_cfg_file}"    # NEXUS-48573
    # NOTE: disabling analytics may fail to start on several versions
    #grep -qE '^#?nexus.analytics.enabled' "${_cfg_file}" || echo "nexus.analytics.enabled=false" >> "${_cfg_file}"
    # No longer works from 3.83
    #grep -qE '^#?nexus.malware.risk.enabled' "${_cfg_file}" || echo "nexus.malware.risk.enabled=false" >> "${_cfg_file}"
    #grep -qE '^#?nexus.malware.risk.on.disk.enabled' "${_cfg_file}" || echo "nexus.malware.risk.on.disk.enabled=false" >> "${_cfg_file}"

    # ${nexus.h2.httpListenerPort:-8082} jdbc:h2:file:./nexus (no username)
    grep -qE '^#?nexus.h2.httpListenerEnabled' "${_cfg_file}" || echo "nexus.h2.httpListenerEnabled=true" >> "${_cfg_file}"
    # Binary (or HA-C) for 'connect remote:hostname/component admin admin'
    grep -qE '^#?nexus.orient.binaryListenerEnabled' "${_cfg_file}" || echo "nexus.orient.binaryListenerEnabled=true" >> "${_cfg_file}"
    # For OrientDB studio (hostname:2480/studio/index.html) (removed)
    #grep -qE '^#?nexus.orient.httpListenerEnabled' "${_cfg_file}" || echo "nexus.orient.httpListenerEnabled=true" >> "${_cfg_file}"
    #grep -qE '^#?nexus.orient.dynamicPlugins' "${_cfg_file}" || echo "nexus.orient.dynamicPlugins=true" >> "${_cfg_file}"
    # To workaround: org.yaml.snakeyaml.error.YAMLException: The incoming YAML document exceeds the limit: 25165824 code points.
    grep -qE '^#?nexus.helm.yaml.max.bytes' "${_cfg_file}" || echo "nexus.helm.yaml.max.bytes=36700160" >> "${_cfg_file}"

    if grep -q "^nexus.datastore.clustered.enabled=true" ${_cfg_file} && [ "${_current_port}" != "8081" ]; then
        echo "WARN: nexus.datastore.clustered.enabled=true is set, so not changing the customised port: ${_current_port}" >&2; sleep 3;
        return 0
    fi

    # From 3.86
    grep -qE '^#?nexus.security.oauth2.enabled' "${_cfg_file}" || echo "nexus.security.oauth2.enabled=true" >> "${_cfg_file}" # PR14446
    # If postgresql, append the below, but currently checking `nexus.datastore.enabled=true`
    if grep -qE '^nexus.datastore.enabled=true' "${_cfg_file}"; then
        grep -qE '^#?nexus.jwt.enabled' "${_cfg_file}" || echo "nexus.jwt.enabled=true" >> "${_cfg_file}"   # PR14446
        grep -qE '^#?nexus.jwt.expiry' "${_cfg_file}" || echo "nexus.jwt.expiry=28800" >> "${_cfg_file}"    # NEXUS-43312 (only HA though)
    fi
    # From probably 3.88
    grep -qE '^#?nexus.reconcile.task.enabled' "${_cfg_file}" || echo "nexus.reconcile.task.enabled=true" >> "${_cfg_file}" # PR14446
    # From 3.93.0. Added this to avoid 429 'Too many authentication attempts'
    #grep -qE '^#?nexus.auth.ratelimit.enabled' "${_cfg_file}" || echo "nexus.auth.ratelimit.enabled=false" >> "${_cfg_file}"

    # If no port specified, checking if the default port 8081 is available
    # If the port is specified and if it's not available, starting this Nexus should fail.
    if [ -z "${_port}" ]; then
        _port="$(_find_app_port "${_current_port}" "8081")"
    fi

    # update the config with the port
    if [ -n "${_port}" ]; then
        if [ "${_port}" != "8081" ]; then
            echo "WARN: Using non default port *** '${_port}' !! (export _NEXUS_URL=\"http://localhost:${_port}\")" >&2; sleep 3;
        elif [ "${_port}" != "${_current_port}" ]; then
            echo "WARN: Changing port to *** '${_port}' *** from ${_current_port} !!" >&2; sleep 3;
        fi
        sed -i'' -E "s/^application-port=.*/application-port=${_port}/" "${_cfg_file}"
        if ! grep -qE "^application-port=${_port}" "${_cfg_file}"; then
            echo "WARN: Failed to confirm port: '${_port}' in ${_cfg_file}" >&2; sleep 5;
            #return 1
        fi
    fi

    if [ -z "${_port_ssl}" ]; then
        _port_ssl="$(_find_app_port "${_current_port_ssl}" "8443")"
    fi
    # Change the SSL port only if the SSL port is already configured
    if [ -n "${_current_port_ssl}" ]; then
        if [ -n "${_port_ssl}" ] && [ "${_port_ssl}" != ${_current_port_ssl} ]; then
            echo "WARN: Updating HTTPS port to *** '${_port_ssl}' *** !!" >&2; sleep 3;
            sed -i'' -E "s/^application-port-ssl=.*/application-port-ssl=${_port_ssl}/" "${_cfg_file}"
            if ! grep -qE "^application-port-ssl=${_port_ssl}" "${_cfg_file}"; then
                echo "ERROR: Failed to update HTTPS port to '${_port_ssl}'" >&2; sleep 3;
                return 1
            fi
        fi
    fi
}
function _find_app_port() {
    local _current_port="${1}"
    local _checking_port="${2:-"8081"}"
    local _up_to="${3:-4}"
    local _start_from="${4:-0}"
    local _skip_regex="${5}"
    local _port=""

    # If the current port is using totally different port (out of the range), not finding alternative port
    if [ -n "${_current_port}" ] && [ ${_current_port} -gt $((_checking_port + _start_from + _up_to)) ]; then
        echo "WARN: the port is customised, so not changing (${_current_port})" >&2;
        return 0
    fi

    local _listening_pid="$(lsof -ti:${_checking_port} -sTCP:LISTEN 2>/dev/null)"
    if [ -z "${_listening_pid}" ]; then
        _port="${_checking_port}"
    else
        # If no port specified, checking if the _checking_port to _up_to is available
        for _i in $(seq ${_start_from} ${_up_to}); do
            _p=$((_checking_port + _i))
            # Mac's netstat is too different, and lsof may not be available, but curl needs http or https
            _listening_pid="$(lsof -ti:${_p} -sTCP:LISTEN 2>/dev/null)"
            if [ -z "${_listening_pid}" ]; then
                if [ -n "${_skip_regex}" ] && [[ "${_p}" =~ ${_skip_regex} ]]; then
                    continue
                fi
                _port="${_p}"
                break
            fi
        done
    fi

    if [ -z "${_port}" ] && [ -n "${_current_port}" ]; then
        # If couldn't find the port and if the current port is not in use, using the current port
        _listening_pid="$(lsof -ti:${_current_port} -sTCP:LISTEN 2>/dev/null)"
        if [ -z "${_listening_pid}" ]; then
            _port="${_current_port}"
        fi
    fi

    if [ -n "${_port}" ]; then
        echo "${_port}"
        return 0
    fi
    return 1
}

#_RECREATE_DB
function setDbConn() {
    local _dbname="${1:-"${DATABASE_NAME}"}"
    local _isIQ="${2}"
    local _baseDir="${3:-"."}"

    local _dbusr="${DATABASE_USERNAME}"
    local _dbpwd="${DATABASE_PASSWORD}"
    local _dbhost="${DATABASE_HOSTNAME}"
    local _dbport="${DATABASE_PORT}"
    local _dbschema="${DATABASE_SCHEMA}"    # for Nexus3

    if [ -z "${_dbname%/}" ] || [ -d "${_dbname%/}" ]; then
        echo "setDbConn: Not doing anything as _dbname is empty or directory" >&2
        return 0
    fi

    # if my special script for PostgreSQL exists, create DB user and database
    if [ -s "$HOME/IdeaProjects/samples/bash/utils_db.sh" ]; then
        source $HOME/IdeaProjects/samples/bash/utils.sh
        source $HOME/IdeaProjects/samples/bash/utils_db.sh
        _RECREATE_DB=${_RECREATE_DB} _postgresql_create_dbuser "${_dbusr}" "${_dbpwd}" "${_dbname}" "${_dbschema}"
    fi

    local _work_dir="$(find ${_baseDir%/} -mindepth 1 -maxdepth 2 -type d -path '*/sonatype-work/*' -name 'nexus3' | sort -V | tail -n1)"

    if [ -z "${_dbname}" ]; then
        if echo "${JAVA_TOOL_OPTIONS}" | grep -q "nexus.datastore.nexus.schema="; then
            echo "${JAVA_TOOL_OPTIONS}"
            return 0
        fi
    fi

    if [[ ! "${_isIQ}" =~ ^[yY] ]] && [ -d "${_work_dir%/}" ]; then
        mkdir -v -p "${_work_dir%/}/etc/fabric"
        # TODO: how about maxConnectionLifetimeSeconds?
        cat << EOF > "${_work_dir%/}/etc/fabric/nexus-store.properties"
jdbcUrl=jdbc\:postgresql\://$(hostname -f)\:5432/${_dbname}?targetServerType=primary
username=${_dbusr}
password=${_dbpwd}
schema=${_dbschema:-"public"}
maximumPoolSize=40
advanced=maxLifetime\=30000
EOF
        if [ -s "${_work_dir%/}/etc/fabric/nexus-store.properties" ]; then
            cat ${_work_dir%/}/etc/fabric/nexus-store.properties | grep -v password
            return 0
        fi
    elif [[ "${_isIQ}" =~ ^[yY] ]]; then
        local _config_yml="$(find ${_baseDir%/} -mindepth 1 -maxdepth 2 -type f -name 'config.yml' | sort -V | head -n1)"
        if [ -s "${_config_yml}" ]; then
            cat <<EOF > ${_config_yml}
$(sed -n '/^database:/q;p' ${_config_yml})
database:
  type: postgresql
  hostname: ${_dbhost:-"localhost"}
  port: ${_dbport:-"5432"}
  name: ${_dbname}
  username: ${_dbusr}
  password: ${_dbpwd}
EOF
            return 0
        fi
    fi

    echo "WARN: Did not update the config yaml for database config." >&2
    return 1
    # If no config file is set, can use JAVA_TOOL_OPTIONS, but not doing it for now
    #local _java_opts="-Dnexus.datastore.enabled=true -Dnexus.datastore.nexus.jdbcUrl=\"jdbc:postgresql://$(hostname -f):5432/${_dbname}\" -Dnexus.datastore.nexus.username=\"${_dbusr}\" -Dnexus.datastore.nexus.password=\"${_dbpwd}\" -Dnexus.datastore.nexus.schema=${_dbschema} -Dnexus.datastore.nexus.advanced=maxLifetime=600000 -Dnexus.datastore.nexus.maximumPoolSize=10"
    #_java_opts="-Ddw.database.type=postgresql -Ddw.database.hostname=$(hostname -f) -Ddw.database.port=5432 -Ddw.database.name=${_dbname%/} -Ddw.database.username=${_dbusr} -Ddw.database.password=${_dbpwd} ${_java_opts}"
}

# NEXUS-29730 java.lang.NoClassDefFoundError: com/sun/jna/Platform
# https://docs.oracle.com/javase/8/docs/technotes/guides/standards/#:~:text=endorsed.,endorsed.
function _nexus29730() {
    local _base_dir="${1:-"."}"
    local _good_jar_root="${2:-"/var/tmp/share/java/libs"}"
    if [ ! -s "${_good_jar_root%/}/system/net/java/dev/jna/jna/5.11.0/jna-5.11.0.jar" ]; then
        echo "WARN: No good jar (${_good_jar_root%/}/system/net/java/dev/jna/jna/5.11.0/jna-5.11.0.jar)"
        return 1
    fi
    #local _endorsed="$(find ${_base_dir%/} -maxdepth 4 -type d -name endorsed -path '*/lib/*'| sort | tail -n1)"
    #cp -v -f ${_good_jar_root%/}/system/net/java/dev/jna/jna/5.11.0/jna-5.11.0.jar ${_endorsed%/}/ || return $?
    #cp -v -f ${_good_jar_root%/}/system/net/java/dev/jna/jna-platform/5.11.0/jna-platform-5.11.0.jar ${_endorsed%/}/ || return $?
    find ${_base_dir%/}/nexus-3.* -type f -path '*/system/net/java/dev/jna/jna/*' -name "jna-*.jar" | while read -r _jar; do
        if [[ "${_jar}" =~ /jna-[0-5]\.[0-9]\.[0-9]\.jar ]]; then
            cp -v -f ${_good_jar_root%/}/system/net/java/dev/jna/jna/5.11.0/jna-5.11.0.jar ${_jar}
        fi
    done
    find ${_base_dir%/}/nexus-3.* -type f -path '*/system/net/java/dev/jna/jna-platform/*' -name "jna-*.jar" | while read -r _jar; do
        if [[ "${_jar}" =~ /jna-platform-[0-5]\.[0-9]\.[0-9]\.jar ]]; then
            cp -v -f ${_good_jar_root%/}/system/net/java/dev/jna/jna-platform/5.11.0/jna-platform-5.11.0.jar ${_jar}
        fi
    done
}

# To install 2nd instance: _NXRM3_INSTALL_PORT=8083 _NXRM3_INSTALL_DIR=./nxrm_3.42.0-01_test nxrm3Install 3.42.0-01
# Re-create database: _RECREATE_DB=Y`
# To upgrade (from ${_dirname}/): tar -xvf $HOME/.nexus_executable_cache/nexus-3.56.0-01-mac.tgz
function nxrm3Install() {
    if [ -s "$HOME/IdeaProjects/samples/bash/setup_nexus3_repos.sh" ]; then
        source "$HOME/IdeaProjects/samples/bash/setup_nexus3_repos.sh" || return $?
        _RECREATE_ALL="${_RECREATE_ALL:-"Y"}" f_install_nexus3 "$@"
    fi
}

# Without this functipn:
#   mkdir -v -p -m777 /var/tmp/share/sonatype/nxrm3docker
#   docker run --init -d -p 18881:8081 --name=nxrm3docker -e INSTALL4J_ADD_VM_PARAMS="-Dnexus-context-path=/nexus -Djava.util.prefs.userRoot=/nexus-data" -v /var/tmp/share:/var/tmp/share -v /var/tmp/share/sonatype/nxrm3docker:/nexus-data sonatype/nexus3:latest

#nxrmDocker "" "nxrm3-test" "8181:8081 8543:8443 15000:5000" #"--read-only -v /tmp/nxrm3-test:/tmp" or --tmpfs /tmp:noexec
# For new installation, creating local dir for /nexus-data
#_NEXUS_DATA_LOCAL="/var/tmp/share/sonatype/nxrm3-data-test";
#mkdir -v -p -m777 ${_NEXUS_DATA_LOCAL}

# HTTPS/SSL
#mkdir -v -p "${_NEXUS_DATA_LOCAL}/etc/ssl";
# NOTE: copy jetty-https.xml and keystore.jks into above directory
#       -Dapplication-port-ssl=8443 does not work
#chown -R 200:200 "${_NEXUS_DATA_LOCAL}";
#docker run --init -d -p 18081:8081 -p 18443:8443 --name=nxrm3dockerWithHTTPS --tmpfs /tmp:noexec -e INSTALL4J_ADD_VM_PARAMS="-Djava.util.prefs.userRoot=/nexus-data -Dssl.etc=\${karaf.data}/etc/ssl -Dnexus-args=\${jetty.etc}/jetty.xml,\${jetty.etc}/jetty-https.xml,\${jetty.etc}/jetty-requestlog.xml" -v /var/tmp/share:/var/tmp/share -v ${_NEXUS_DATA_LOCAL}:/nexus-data dh1.standalone.localdomain:5000/sonatype/nexus3:latest

# Sample JVM options 1 (default)
#export INSTALL4J_ADD_VM_PARAMS="-Djava.util.prefs.userRoot=/nexus-data -XX:ActiveProcessorCount=2 -Xms2g -Xmx2g -XX:MaxDirectMemorySize=2g -Dnexus.licenseFile=/var/tmp/share/sonatype/sonatype-license.lic -Dnexus.security.randompassword=false"
# Sample JVM options 2: PostgreSQL (create database 'nxrmdocker' first)
#export INSTALL4J_ADD_VM_PARAMS="${INSTALL4J_ADD_VM_PARAMS} -Dnexus.datastore.enabled=true -Dnexus.datastore.nexus.jdbcUrl=jdbc:postgresql://$(ipconfig getifaddr $(route -n get default | awk '$1=="interface:" { print $2 }') | head -n1):5432/nxrmdocker?ssl=true\&sslmode=prefer -Dnexus.datastore.nexus.username=nexus -Dnexus.datastore.nexus.password=nexus123 -Dnexus.datastore.nexus.maximumPoolSize=10 -Dnexus.datastore.nexus.advanced=maxLifetime=600000"
# Sample JVM options 3: H2
#export INSTALL4J_ADD_VM_PARAMS="${INSTALL4J_ADD_VM_PARAMS} -Dnexus.datastore.enabled=true -Dnexus.h2.httpListenerEnabled=true"
alias rmDocker='nxrmDocker'
function nxrmDocker() {
    local _tag="${1:-"latest"}" # 3.45.1 (no minor version), 3.70.1-java17-ubi
    local _name="${2-"nxrm-${_tag}"}"
    local _ports="${3:-"8081:8081 8443:8443 8082:8082 15000:15000"}"
    local _extra_opts="${4}"    # this is docker options not INSTALL4J_ADD_VM_PARAMS. eg --platform=linux/amd64

    local _work_dir="${_WORK_DIR:-"/var/tmp/share"}"
    local _container_share_dir="/var/tmp/share"
    local _docker_host="${_DOCKER_HOST}"  #:-"dh1.standalone.localdomain:5000"
    [ -z "${_name}" ] && _name="nxrm3-${_tag}"

    local _nexus_data="${_work_dir%/}/sonatype/${_name}-data"
    if [ ! -d "${_nexus_data%/}" ]; then
        mkdir -p -m 777 "${_nexus_data%/}" || return $?
    fi
    local _p=""
    if [ -n "${_ports}" ]; then
        local _first_one_checked=false
        for _p_p in ${_ports}; do
            if [[ "${_p_p}" =~ ^([0-9]+):([0-9]+)$ ]]; then
                if ! ${_first_one_checked} && curl -m1 -sIf -k "http://127.0.0.1:${BASH_REMATCH[1]}" &>/dev/null; then
                    local _new_port=$(( ${BASH_REMATCH[1]} + 10000 ))
                    echo "WARN: Port ${BASH_REMATCH[1]} is already in use. Using ${_new_port}:${BASH_REMATCH[2]}"; sleep 2
                    _p="-p ${_new_port}:${BASH_REMATCH[2]} ${_p% }"
                else
                    _p="-p ${_p_p} ${_p% }"
                fi
                _first_one_checked=true
            fi
        done
    fi

    local _my_params="-XX:ActiveProcessorCount=2 -Xms2g -Xmx2g -Djava.util.prefs.userRoot=/tmp/javaprefs" # no need to be /nexus-data
    _my_params="${_my_params} -Dnexus.security.randompassword=false -Dnexus.onboarding.enabled=false -Dnexus.script.allowCreation=true -Dnexus.assetBlobCleanupTask.blobCreatedDelayMinute=0"
    #local _license="$(ls -1t ${_work_dir%/}/sonatype/*.lic 2>/dev/null | head -n1)"
    local _license="${_work_dir%/}/sonatype/sonatype-license.lic"
    if [ -s "${_license}" ]; then
        local _license_filename="$(basename "${_license}")"
        _my_params="${_my_params} -Dnexus.licenseFile=${_container_share_dir%/}/sonatype/${_license_filename}"
    else
        echo "WARN: No license file ${_license} found"; sleep 3
    fi
    [ -n "${INSTALL4J_ADD_VM_PARAMS}" ] && _my_params="${_my_params} ${INSTALL4J_ADD_VM_PARAMS}"

    local _opts="--name=${_name}"
    _opts="${_opts} -e LANG=C.UTF-8 -e LC_ALL=C.UTF-8"  # NEXUS-43790
    _opts="${_opts} -e INSTALL4J_ADD_VM_PARAMS=\"${_my_params}\""
    # :z or :Z for SELinux https://docs.docker.com/storage/bind-mounts/#configure-the-selinux-label
    [ -d "${_work_dir%/}" ] && _opts="${_opts} -v ${_work_dir%/}:${_container_share_dir%/}:z"
    [ -d "${_nexus_data%/}" ] && _opts="${_opts} -v ${_nexus_data%/}:/nexus-data:z"
    [ -n "${_extra_opts}" ] && _opts="${_opts} ${_extra_opts}"  # Should be last to overwrite

    [ -n "${_docker_host}" ] && _docker_host="${_docker_host%/}/"
    local _cmd="docker run --init -d ${_p} ${_opts} ${_docker_host%/}sonatype/nexus3:${_tag}"
    echo "${_cmd}"
    eval "${_cmd}"
    echo "To get the admin password:
    docker exec -ti ${_name} cat /nexus-data/admin.password"
    # If fails on Arm Mac, softwareupdate --install-rosetta --agree-to-license
}

# To start local (on Mac) IQ server, do not forget to delete LDAP and populate HTTP proxy (and DNS), also reset admin.
#   _CUSTOM_DNS="$(hostname -f)" iqStart
# export JAVA_TOOL_OPTIONS="-javaagent:$HOME/IdeaProjects/samples/misc/delver.jar=$HOME/IdeaProjects/samples/misc/delver-conf.xml"
# _H2_WEB=Y iqStart
alias iqStartLatest='iqStart "$HOME/Documents/tests/nxiq_latest_nxiqlatest"'
function iqStart() {
    local _base_dir="${1:-"."}"
    local _java_opts="${2-"-XX:ActiveProcessorCount=2 -Xmx4g -agentlib:jdwp=transport=dt_socket,server=y,address=*:5006,suspend=${_SUSPEND:-"n"}"}"
    local _h2_jar="${3:-"$HOME/IdeaProjects/libs/h2-1.4.196.jar"}"
    local _loader_jar="${4:-"$HOME/IdeaProjects/product-support-nexus-tools/nexustools/src/nexustools/booter/support-zip-loader-v2.jar"}"
    #local _java_opts=${@:2}
    local _java_opts_common="${_JAVA_OPTS_COMMON-"-XX:ActiveProcessorCount=2 -Xmx4g"}"
    #_java_opts_common="${_java_opts_common} -XX:+PrintGCDetails -XX:+PrintGCDateStamps -XX:+PrintGCCause -XX:+PrintClassHistogramAfterFullGC -XX:+UseGCLogFileRotation -XX:NumberOfGCLogFiles=10 -XX:GCLogFileSize=100M -Xloggc:/tmp/iq-gc_%p_%t.log"

    # If _base_dir is not '.', cd to it as config.yml may uses relative paths
    if [ "${_base_dir%/}" != "." ]; then
        cd "${_base_dir%/}" || return $?
    fi

    local _jar_file="$(find -L "${_base_dir%/}" -maxdepth 3 -type f -name 'insight-brain-service*.jar' -o -name 'nexus-iq-server*.jar' 2>/dev/null | sort -V | tail -n1)"
    [ -z "${_jar_file}" ] && return 11
    local _cfg_file="./config.yml"
    if [ ! -s "${_cfg_file}" ]; then
        _cfg_file="$(find -L "${_base_dir%/}" -maxdepth 3 -type f -name 'spt-boot.yml' 2>/dev/null | sort -V | tail -n1)"
    fi
    # If customised yml file is not found, try to find config.yml and update it with some default values
    if [ -z "${_cfg_file}" ]; then
        _cfg_file="$(find -L "${_base_dir%/}" -maxdepth 3 -type f -name 'config.yml' 2>/dev/null | sort -V | tail -n1)"
        [ -z "${_cfg_file}" ] && return 12
        local _work_dir="$(sed -n -E 's/sonatypeWork[[:space:]]*:[[:space:]]*(.+)/\1/p' "${_cfg_file}")"
        local _license="$(ls -1t /var/tmp/share/sonatype/*.lic 2>/dev/null | head -n1)"
        [ -z "${_license}" ] && [ -s "${HOME%/}/.nexus_executable_cache/nexus.lic" ] && _license="${HOME%/}/.nexus_executable_cache/nexus.lic"
        [ -s "${_license}" ] && _java_opts="${_java_opts} -Ddw.licenseFile=${_license}"

        # TODO: From v138, most of configs need to use API: https://help.sonatype.com/iqserver/automating/rest-apis/configuration-rest-api---v2
        # 'com.sonatype.insight.brain.migration.SimpleConfigurationMigrator - hdsUrl, enableDefaultPasswordWarning is now configured using the REST API. The configuration in the config.yml or via system properties is obsolete.'
        if [ ! -s "${_cfg_file}.orig" ]; then
            cp -v -p "${_cfg_file}" "${_cfg_file}.orig"
        fi
        #grep -qE '^hdsUrl:' "${_cfg_file}" || echo -e "hdsUrl: https://clm-staging.sonatype.com/\n$(cat "${_cfg_file}")" > "${_cfg_file}"
        grep -qE '^enableDefaultPasswordWarning:' "${_cfg_file}" || echo -e "enableDefaultPasswordWarning: false\n$(cat "${_cfg_file}")" > "${_cfg_file}"
        grep -qE '^baseUrl:' "${_cfg_file}" || echo -e "baseUrl: http://$(hostname -f):8070/\n$(cat "${_cfg_file}")" > "${_cfg_file}"

        # TODO: this section is not perfect. Assuming a space after 'port:'. If the port has been changed, it will not be found.
        # Need to check admin port 8071 first
        local _no_default_port=false
        if grep -qE '^\s+port: 8071$' "${_cfg_file}"; then
            local _port="$(_find_app_port "" "8071" "" "100")"
            if [ -n "${_port}" ] && [ "${_port}" != "8071" ]; then
                echo "WARN: Changing IQ *ADMIN* port to *** '${_port}' *** from 8071 !!" >&2; sleep 3;
                sed -i'.tmp' 's/port: 8071/port: '${_port}'/g' "${_cfg_file}"
            fi
        else
            echo "WARN: No IQ *ADMIN* port 8071 found in ${_cfg_file}" >&2
            _no_default_port=true
        fi
        if grep -qE '^\s+port: 8070$' "${_cfg_file}"; then
            local _port="$(_find_app_port "" "8070" "" "100" "(8071|8171)")"
            if [ -n "${_port}" ] && [ "${_port}" != "8070" ]; then
                echo "WARN: Changing IQ port to *** '${_port}' *** from 8070 !!" >&2; sleep 3;
                sed -i'.tmp' 's/port: 8070/port: '${_port}'/g' "${_cfg_file}"
            fi
        else
            echo "WARN: No IQ port 8070 found in ${_cfg_file}" >&2
            _no_default_port=true
        fi
        # IQ default might be 8443, but would like to use 8470 is default
        grep -qE '^\s+port: 8443$' "${_cfg_file}" && sed -i'.tmp' 's/port: 8443/port: 8470/g' "${_cfg_file}"
        if grep -qE '^\s+port: 8470$' "${_cfg_file}"; then
            local _port="$(_find_app_port "" "8470" "" "100" "(8471|8571)")"
            if [ "${_port}" != "8470" ]; then
                echo "WARN: Changing IQ port to *** '${_port}' *** from 8470 !!" >&2; sleep 3;
                sed -i'.tmp' 's/port: 8470/port: '${_port}'/g' "${_cfg_file}"
            fi
        else
            echo "WARN: No IQ port 8470 found in ${_cfg_file}" >&2
            _no_default_port=true
        fi
        if ${_no_default_port}; then
            grep -E '^\s+port:\s*' "${_cfg_file}"; sleep 3;
        fi

        grep -qE '^\s*threshold:\s*INFO$' "${_cfg_file}" && sed -i'.tmp' 's/threshold: INFO/threshold: ALL/g' "${_cfg_file}"
        grep -qE '^\s*level:\s*(DEBUG|TRACE)$' "${_cfg_file}" || sed -i'.tmp' -E 's/level: .+/level: DEBUG/g' "${_cfg_file}"
        if ! grep -qE '^\s+"?com.sonatype.insight.policy.violation' "${_cfg_file}"; then
            # NOTE: indents matter for below lines. Mac's sed doesn't work with '/a'
            echo "$(sed '/^  loggers:/q' "${_cfg_file}")
    com.sonatype.insight.policy.violation:
      appenders:
      - type: file
        currentLogFilename: ./log/policy-violation.log
        archivedLogFilenamePattern: ./log/policy-violation-%d.log.gz
        archivedFileCount: 5
$(sed -n "/^  loggers:/,\$p" ${_cfg_file} | grep -v '^  loggers:')" > "${_cfg_file}"
        fi
        [ -f "${_cfg_file}.tmp" ] && rm -v "${_cfg_file}.tmp"
    fi

    if [[ "${_java_opts}" =~ agentlib:jdwp ]] && [[ "${JAVA_TOOL_OPTIONS}" =~ agentlib:jdwp ]]; then
        echo "WARN: Unsetting JAVA_TOOL_OPTIONS = ${JAVA_TOOL_OPTIONS}"; sleep 3
        unset JAVA_TOOL_OPTIONS
    fi

    _java_home "${_jar_file}"
    local _java="java"
    if [ -n "${JAVA_HOME}" ]; then
        echo "Using java from JAVA_HOME=${JAVA_HOME}"
        _java="${JAVA_HOME%/}/bin/java"
    else
        local _bundle_java="$(find . -executable -type f -name 'java' -path '*/bin/*' | sort -V | tail -n1)"
        if [ -n "${_bundle_java}" ]; then
            echo "Using java from bundled ${_bundle_java}"
            _java="${_bundle_java}"
        fi
    fi


    if [ -n "${_CUSTOM_DNS}" ]; then
        # TODO: it stopped working with 127.0.0.1
        _java_opts="${_java_opts} -Dsun.net.spi.nameservice.nameservers=${_CUSTOM_DNS} -Dsun.net.spi.nameservice.provider.1=dns,sun"
        # NOTE: below does not work for SCM due to the change added in INT-5729
        #       https://help.sonatype.com/en/http-proxy-server-configuration-rest-api.html
        _java_opts="${_java_opts} -Dhttp.proxyHost=non-existing-hostname -Dhttp.proxyPort=8800 -Dhttp.nonProxyHosts=\"*.sonatype.com\""

        local _console=""
        if [ -s "${_work_dir:-"."}/data/ods.h2.db" ]; then
            if [ -s "${HOME%/}/IdeaProjects/samples/misc/h2-console.jar" ]; then
                _console="${_java} -jar ${HOME%/}/IdeaProjects/samples/misc/h2-console.jar ${_work_dir:-"."}/data/ods.h2.db"
            fi
        elif type psql &>/dev/null; then
            eval "$(grep "^database:" -A7 "${_cfg_file}" | sed -n -E 's/^ +([^:]+): *(.+)$/\1=\2/p')"
            if [ "${type}" == "postgresql" ]; then
                _console="PGPASSWORD=${password} psql -h ${hostname} -p ${port} -U ${username} -d ${name}"
            fi
        fi
        if [ -z "${_console}" ]; then
            echo "no DB console (h2 or psql)"
            return 11
        fi

        if [ -s "${_work_dir:-"."}/data/ods.h2.db" ] && [ ! -f "${_work_dir:-"."}/data/ods.h2.db.gz" ]; then
            echo "No ${_work_dir:-"."}/data/ods.h2.db.gz. Gzip-ing ods.h2.db file ..."; sleep 3
            gzip -k "$(readlink -f "${_work_dir:-"."}/data/ods.h2.db")" || return $?
        else
            echo "WARN Not making a backup of database ${_work_dir:-"."}/data/ods.h2.db"; sleep 5;
        fi

        echo "*** reset-admin *** "; sleep 3;
        ${_java} -jar ${_jar_file} reset-admin ${_cfg_file} || return $?

        echo "*** Updating DB with '${_console}' ***"; sleep 3;
        _iqStartSQLs | eval "${_console}" || return $?
    fi

    if [ -n "${_java_opts_common}" ]; then
        _java_opts="${_java_opts_common} ${_java_opts}"
    fi

    local _cmd="${_java} ${_java_opts} -Dfile.encoding=UTF-8 -Dsun.jnu.encoding=UTF-8 -jar \"${_jar_file}\" server \"${_cfg_file}\""
    if [[ "${_H2_WEB}" =~ [yY] ]] && ! grep -q '^database:' ${_cfg_file} && [ -s "${_h2_jar}" ] && [ -s "${_loader_jar}" ]; then
        _cmd="${_java} ${_java_opts} -cp ${_jar_file}:${_h2_jar}:${_loader_jar} com.sonatype.insight.brain.supportloader.StartIqWithH2 ${_cfg_file}"
    fi

    if [ "${_base_dir%/}" == "." ]; then
        echo "# ${_cmd} 2>/tmp/iq-server_$$.err | tee /tmp/iq-server_$$.out"
        eval "${_cmd}" 2>/tmp/iq-server_$$.err | tee /tmp/iq-server_$$.out
    else
        echo "# WARN: ${_cmd} >/tmp/iq-server_$$.out 2>/tmp/iq-server_$$.err &"
        sleep 2
        eval "${_cmd}" >/tmp/iq-server_$$.out 2>/tmp/iq-server_$$.err &
        local _pid=$!
        cd - &>/dev/null
        sleep 2
        tail -f /tmp/iq-server_$$.*
        echo "IQ Server might be still running" # Java PID is not same as _pid
        type jps &>/dev/null && jps -l | grep -E 'insight-brain-service|nexus-iq-server'
    fi
    #if [ ${PIPESTATUS[0]} -ne 0 ]; then
    #    echo "WARN: May need 'export JAVA_HOME=${JAVA_HOME_17}' (${PIPESTATUS[0]})"
    #    return ${PIPESTATUS[0]}
    #fi
}
function _iqStartSQLs() {
#UPDATE insight_brain_ods.source_control SET remediation_pull_requests_enabled = false, status_checks_enabled = false, pull_request_commenting_enabled = false, source_control_evaluations_enabled = false;
#update insight_brain_ods.user set password = '' where username is not null;
# TODO
#truncate table insight_brain_ods.user_token;
#truncate table insight_brain_ods.saml_configuration;
#truncate table insight_brain_ods.jira_configuration;
#truncate table insight_brain_ods.crowd_configuration;
#truncate table insight_brain_ods.artifactory_connection;
    cat << EOF
UPDATE insight_brain_ods.ldap_connection SET hostname = hostname || '.sptboot' WHERE hostname not like '%.sptboot';
UPDATE insight_brain_ods.mail_configuration SET hostname = hostname || '.sptboot' WHERE hostname not like '%.sptboot';
DELETE FROM insight_brain_ods.proxy_server_configuration;
INSERT INTO insight_brain_ods.proxy_server_configuration (proxy_server_configuration_id, hostname, port, exclude_hosts) VALUES ('proxy-server-configuration', 'non-existing-hostname', 8800, '*.sonatype.com');
INSERT INTO insight_brain_ods.system_configuration_property (system_configuration_property_id, name, value) VALUES (md5(random()::text), 'internalFirewallOnboardingEnabled', false) on conflict do nothing;
UPDATE insight_brain_ods.source_control SET token = 'dRSAUHA92JkHPb7295V8U/OPBHVh8dDrxs0kv9nMz7JZmR8vX+JXbplxHs+rB+lQv+6QvpU2XCnca//TS1ZNOg==' WHERE token IS NOT NULL AND token <> '';
UPDATE insight_brain_ods.webhook set secret_key = '<removed>' where webhook_id is not null;
EOF
# the last query for 'system_configuration_property' is to avoid "Unable to decrypt SourceControl token"
}

# NOTE: Below will overwrite config.yml, so saving and restoring
# To upgrade (from ${_dirname}/): mv -v ./config.yml{,.orig} && tar -xvf $HOME/.nexus_executable_cache/nexus-iq-server-1.169.0-01-bundle.tar.gz && cp -p -v ./config.yml{.orig,}
function iqInstall() {
    if [ -s "$HOME/IdeaProjects/samples/bash/setup_nexus_iq.sh" ]; then
        source "$HOME/IdeaProjects/samples/bash/setup_nexus_iq.sh" || return $?
        f_install_iq "$@"
    fi
}

#echo "jdk.tls.disabledAlgorithms=SSLv3, RC4, DES, MD5withRSA, 3DES_EDE_CBC" > $HOME/share/sonatype/nxiq-latest-data/custom_java.security
#export JAVA_OPTS="-Djava.security.properties=/sonatype-work/custom_java.security"
#iqDocker "1.191.0" "" "8170:8070 8171:8071" #"--read-only -v /tmp/nxiq-test:/tmp"
function iqDocker() {
    local _tag="${1:-"latest"}"
    local _name="${2-"nxiq-${_tag}"}"
    local _ports="${3:-"8070:8070 8071:8071 8444:8444"}"
    local _extra_opts="${4}"    # --platform=linux/amd64

    local _work_dir="${_WORK_DIR:-"/var/tmp/share"}"
    local _container_share_dir="/var/tmp/share"
    local _docker_host="${_DOCKER_HOST}"  #:-"dh1.standalone.localdomain:5000"
    local _nexus_data="${_work_dir%/}/sonatype/${_name}-data"
    [ ! -d "${_nexus_data%/}/etc" ] && mkdir -p -m 777 "${_nexus_data%/}/etc"
    [ ! -d "${_nexus_data%/}/log" ] && mkdir -p -m 777 "${_nexus_data%/}/log"
    local _p=""
    local _p8070="8070"
    if [ -n "${_ports}" ]; then
        local _first_one_changed=false
        for _p_p in ${_ports}; do
            if [[ "${_p_p}" =~ ^([0-9]+):([0-9]+)$ ]]; then
                local _host_port="${BASH_REMATCH[1]}"
                local _container_port="${BASH_REMATCH[2]}"
                local _new_port=$(( ${BASH_REMATCH[1]} + 10000 ))
                #_wait_url "http://127.0.0.1:${BASH_REMATCH[1]}" "1" "0"
                if ! ${_first_one_changed} && curl -m1 -sIf -k "http://127.0.0.1:${_host_port}" &>/dev/null; then
                    echo "WARN: Port ${_host_port} is already in use. Using ${_new_port}:${_container_port}"; sleep 2
                    _p="-p ${_new_port}:${_container_port} ${_p% }"
                    _first_one_changed=true
                elif ${_first_one_changed}; then
                    _p="-p ${_new_port}:${_container_port} ${_p% }"
                else
                    _p="-p ${_p_p} ${_p% }"
                fi
                if [ "${_container_port}" == "8070" ]; then
                    _p8070="${_host_port}"
                fi
            fi
        done
    fi
    local _opts="--name=${_name}"
    local _java_opts="-XX:ActiveProcessorCount=2 -Xms2703m -Xmx2703m" #"-Ddw.dbCacheSizePercent=50 -Ddw.needsAcknowledgementOfInitialDashboardFilter=true"
    # NOTE: symlink of *.lic does not work with -v
    #local _license="$(ls -1t ${_work_dir%/}/sonatype/*.lic 2>/dev/null | head -n1)"
    local _license="${_work_dir%/}/sonatype/sonatype-license.lic"
    if [ -s "${_license}" ]; then
        local _license_filename="$(basename "${_license}")"
        _java_opts="${_java_opts} -Ddw.licenseFile=${_container_share_dir%/}/sonatype/${_license_filename}"
    else
        echo "WARN: No license file ${_license} found"; sleep 3
    fi
    # To use PostgreSQL
    #-e JAVA_OPTS="-Ddw.database.type=postgresql -Ddw.database.hostname=db-server-name.domain.net"
    [ -n "${JAVA_OPTS}" ] && _java_opts="${_java_opts} ${JAVA_OPTS}"
    [ -n "${_java_opts}" ] && _opts="${_opts} -e JAVA_OPTS=\"${_java_opts}\""
    [ -d "${_work_dir%/}" ] && _opts="${_opts} -v ${_work_dir%/}:${_container_share_dir%/}:z"  # :z or :Z for SELinux https://docs.docker.com/storage/bind-mounts/#configure-the-selinux-label
    [ -d "${_nexus_data%/}" ] && _opts="${_opts} -v ${_nexus_data%/}:/sonatype-work"
    [ -s "${_nexus_data%/}/etc/config.yml" ] && _opts="${_opts} -v ${_nexus_data%/}/etc:/etc/nexus-iq-server"
    [ -d "${_nexus_data%/}/log" ] && _opts="${_opts} -v ${_nexus_data%/}/log:/var/log/nexus-iq-server"
    [ -d "${_nexus_data%/}/log" ] && _opts="${_opts} -v ${_nexus_data%/}/log:/opt/sonatype/nexus-iq-server/log" # due to audit.log => fixed from v104
    [ -n "${_extra_opts}" ] && _opts="${_opts} ${_extra_opts}"  # Should be last to overwrite
    [ -n "${_docker_host}" ] && _docker_host="${_docker_host%/}/"
    local _cmd="docker run -d ${_p} ${_opts} ${_docker_host%/}sonatype/nexus-iq-server:${_tag}" # is it better using '--init'?
    echo "${_cmd}"
    eval "${_cmd}"
    if [ -s "$HOME/IdeaProjects/samples/bash/setup_nexus_iq.sh" ]; then
        echo "Waiting for IQ port to update configs ..."
        source "$HOME/IdeaProjects/samples/bash/setup_nexus_iq.sh" || return $?
        export _IQ_URL="http://localhost:${_p8070}/"
        f_config_update
    fi
}


### maven/mvn/nuget/npm related #################################################
alias mvn-sbom='mvn org.cyclonedx:cyclonedx-maven-plugin:makeAggregateBom'

function mvn-purge-local() {
    local __doc__="https://maven.apache.org/plugins/maven-dependency-plugin/examples/purging-local-repository.html"
    local actTransitively="${1:-"false"}"
    local _local_repo="${2}"
    local _remote_repo="${3}"
    local _options="${4-"-X"}"
    [ -n "${_local_repo}" ] && _options="${_options% } -Dmaven.repo.local=${_local_repo}"
    mvn `_mvn_settings "${_remote_repo}"` dependency:purge-local-repository -DactTransitively=${actTransitively} ${_options}
}

# mvn archetype:generate wrapper to use a remote repo
function mvn-arch-gen() {
    local __doc__="https://maven.apache.org/guides/getting-started/maven-in-five-minutes.html"
    local _gav="${1:-"com.example:my-app:1.0"}"
    #local _output_dir="$2"
    local _remote_repo="$2"
    local _local_repo="${3}"    # Not using local repo for this command
    local _options="${4-"-Dorg.slf4j.simpleLogger.showDateTime=true -Dorg.slf4j.simpleLogger.dateTimeFormat=HH:mm:ss,SSS -U -X"}"
    local _type="${5:-"maven-archetype-quickstart"}"

    if [[ "${_gav}" =~ ^" "*([^: ]+)" "*:" "*([^: ]+)" "*:" "*([^: ]+)" "*$ ]]; then
        local _g="${BASH_REMATCH[1]}"
        local _a="${BASH_REMATCH[2]}"
        local _v="${BASH_REMATCH[3]}"
        [ -n "${_local_repo}" ] && _options="${_options% } -Dmaven.repo.local=${_local_repo}"
        #if [ -z "${_output_dir}" ]; then
        #    _options="${_options% } -DoutputDirectory=${_a}"
        #else
        #    _options="${_options% } -DoutputDirectory=${_output_dir}"
        #fi
        mvn `_mvn_settings "${_remote_repo}"` archetype:generate -DgroupId=${_g} -DartifactId=${_a} -DarchetypeArtifactId=${_type} -DarchetypeVersion=${_v} -DinteractiveMode=false ${_options} || return $?
        cd ${_a}
    fi
}

function mvn-package() {
    local __doc__="Wrapper of mvn clean package"
    local _remote_repo="${1}"
    local _local_repo="${2}"
    local _options="${3-"-Dorg.slf4j.simpleLogger.showDateTime=true -Dorg.slf4j.simpleLogger.dateTimeFormat=HH:mm:ss,SSS -U -X"}"
    [ -n "${_local_repo}" ] && _options="${_options% } -Dmaven.repo.local=${_local_repo}"
    mvn `_mvn_settings "${_remote_repo}"` clean package ${_options}
}

# Example to generate 10 versions / snapshots (NOTE: in bash heredoc, 'EOF' and just EOF is different)
: <<'EOF'
_REPO_URL="http://localhost:8081/repository/maven-snapshots/"
_SNAPSHOT="-SNAPSHOT"
#_REPO_URL="https://local.standalone.localdomain:8479/nexus/content/repositories/releases/"
mvn-arch-gen
#mvn-deploy "${_REPO_URL}" "" "nexus"
for v in {1..3}; do
  for a in {1..3}; do
    for g in {1..3}; do
      sed -i.tmp -E "s@^  <groupId>.+</groupId>@  <groupId>com.example${g:-"0"}</groupId>@" pom.xml
      sed -i.tmp -E "s@^  <artifactId>.+</artifactId>@  <artifactId>my-app${a:-"0"}</artifactId>@" pom.xml
      sed -i.tmp -E "s@^  <version>.+</version>@  <version>1.${v:-"0"}${_SNAPSHOT}</version>@" pom.xml
      mvn-deploy "${_REPO_URL}" "" "" "nexus" "" || break
    done || break
  done || break
done
# Download test (need to use group repo):
set -x;mvn-get "com.example1:my-app2:1.3-SNAPSHOT" "http://dh1:8081/repository/maven-group/";set +x
EOF
# Example for testing version sort order
: <<'EOF'
_REPO_URL="http://dh1:8081/repository/maven-hosted/"
for _v in "7.10.0" "7.9.0" "SortTest-1.3.1" "SortTest-1.3.0" "SortTest-1.2.0" "SortTest-1.1.0" "SortTest-1.0.6" "SortTest-1.0.5" "SortTest-1.0.4" "SortTest-1.0.3" "SortTest-1.0.2" "SortTest.SR1" "SortTest"; do
  sed -i.tmp -E "s@^  <version>.*</version>@  <version>${_v}</version>@" pom.xml
  mvn-deploy "${_REPO_URL}" "" "" "nexus" "" || break
done
EOF
function mvn-deploy() {
    local __doc__="Wrapper of mvn clean package deploy"
    local _deploy_repo="${1:-"$(_get_rm_url)repository/maven-hosted/"}"
    local _remote_repo="${2}"
    local _local_repo="${3}"
    local _server_id="${4:-"nexus"}"
    local _options="${5-"-DskipTests -Dorg.slf4j.simpleLogger.showDateTime=true -Dorg.slf4j.simpleLogger.dateTimeFormat=HH:mm:ss,SSS -U -X"}"
    if [ -n "${_deploy_repo}" ]; then
        _options="-DaltDeploymentRepository=${_server_id}::default::${_deploy_repo} ${_options}"
    fi
    [ -n "${_local_repo}" ] && _options="${_options% } -Dmaven.repo.local=${_local_repo}"
    # https://issues.apache.org/jira/browse/MRESOLVER-56     -Daether.checksums.algorithms="SHA256,SHA512"
    mvn `_mvn_settings "${_remote_repo}"` clean package deploy -DcreateChecksum=true ${_options}
}

#mvn-arch-gen
#_get_rm_url
#mvn-get-file "org.apache.httpcomponents:httpclient:4.5.13"
#mvn-dep-file httpclient-4.5.13.jar "com.example:my-app:1.0" "http://dh1.standalone.localdomain:8081/repository/maven-hosted/" "" "-Dclassifier=bin -Dorg.slf4j.simpleLogger.showDateTime=true -Dorg.slf4j.simpleLogger.dateTimeFormat=HH:mm:ss,SSS -U -X"
#Test: get_by_gav "com.example:my-app:1.0" "http://local.standalone.localdomain:8081/repository/repo_maven_hosted/"
function mvn-dep-file() {
    local __doc__="Wrapper of mvn deploy:deploy-file"
    local _file="${1}"
    local _gav="${2:-"com.example:my-app:1.0"}"
    local _remote_repo="$3" # mandatory
    local _server_id="${4:-"nexus"}"
    local _options="${5-"-Dorg.slf4j.simpleLogger.showDateTime=true -Dorg.slf4j.simpleLogger.dateTimeFormat=HH:mm:ss,SSS -U -X"}"

    if [[ "${_gav}" =~ ^" "*([^: ]+)" "*:" "*([^: ]+)" "*:" "*([^: ]+)" "*$ ]]; then
        local _g="${BASH_REMATCH[1]}"
        local _a="${BASH_REMATCH[2]}"
        local _v="${BASH_REMATCH[3]}"
        [ -n "${_remote_repo}" ] && _options="${_options% } -Durl=${_remote_repo}"
        [ -n "${_server_id}" ] && _options="${_options% } -DrepositoryId=${_server_id}"
        # -Daether.checksums.algorithms="SHA256,SHA512"
        mvn `_mvn_settings "${_remote_repo}"` deploy:deploy-file -DcreateChecksum=true -DgroupId=${_g} -DartifactId=${_a} -Dversion=${_v} -DgeneratePom=true -Dfile=${_file} ${_options}
    fi
}

# Using NXRM3's upload (would not work with NXRM2), also this API does not work with snapshot repository
function mvn-upload() {
    local _file="${1}"
    local _gav="${2:-"com.example:my-app:1.0"}"
    local _remote_repo="${3:-"maven-hosted"}"
    local _nexus_url="${4:-"$(_get_rm_url)"}"
    if [ -z "${_file}" ]; then
        if [ ! -f "./junit-4.12.jar" ]; then
            mvn-get-file "junit:junit:4.12" || return $?
        fi
        _file="./junit-4.12.jar"
    fi
    [ -f "${_file}" ] || return 11
    if [[ "${_gav}" =~ ^" "*([^: ]+)" "*:" "*([^: ]+)" "*:" "*([^: ]+)" "*$ ]]; then
        local _g="${BASH_REMATCH[1]}"
        local _a="${BASH_REMATCH[2]}"
        local _v="${BASH_REMATCH[3]}"
        local _ext="${_file##*.}"
        curl -u admin:admin123 -w "  %{http_code} ${_remote_repo} ${_gav}\n" -H "accept: application/json" -H "Content-Type: multipart/form-data" -X POST -k "${_nexus_url%/}/service/rest/v1/components?repository=${_remote_repo}" \
           -F groupId=${_g} \
           -F artifactId=${_a} \
           -F version=${_v} \
           -F asset1=@${_file} \
           -F asset1.extension=${_ext}
    fi
}

# Get one jar (file) by GAV
alias mvn-get='mvn-get-file'
function mvn-get-file() {
    local __doc__="It says mvn- but curl to get a single file with GAV."
    local _gav="${1:-"junit:junit:4.12"}"   # or org.yaml:snakeyaml:jar:1.23
    local _repo_url="${2:-"$(_get_rm_url)repository/maven-group/"}"
    local _user="${3:-"admin"}"
    local _pwd="${4:-"admin123"}"
    local _path=""
    if [[ "${_gav}" =~ ^" "*([^: ]+)" "*:" "*([^: ]+)" "*:" "*([^: ]+)" "*$ ]]; then
        local _g="${BASH_REMATCH[1]}"
        local _a="${BASH_REMATCH[2]}"
        local _v="${BASH_REMATCH[3]}"
        _path="$(echo "${_g}" | sed "s@\.@/@g")/${_a}/${_v}/${_a}-${_v}.jar"
    elif [[ "${_gav}" =~ ^" "*([^: ]+)" "*:" "*([^: ]+)" "*:" "*([^: ]+)" "*:" "*([^: ]+)" "*$ ]]; then
        local _g="${BASH_REMATCH[1]}"
        local _a="${BASH_REMATCH[2]}"
        local _e="${BASH_REMATCH[3]}"
        local _v="${BASH_REMATCH[4]}"
        _path="$(echo "${_g}" | sed "s@\.@/@g")/${_a}/${_v}/${_a}-${_v}.${_e}"
    fi
    [ -z "${_path}" ] && return 11
    curl -v -O -J -L -f -u ${_user}:${_pwd} -k "${_repo_url%/}/${_path#/}" || return $?
    echo "$(basename "${_path}")"
}

# mvn devendency:get wrapper to use remote repo
function mvn-get-with-dep() {
    local __doc__="Wrapper of mvn dependency:get"
    # maven/mvn get/download
    local _gav="${1:-"junit:junit:4.12"}"
    local _remote_repo="$2"
    local _local_repo="${3-"./local_repo"}"
    local _options="${4-"-Dorg.slf4j.simpleLogger.showDateTime=true -Dorg.slf4j.simpleLogger.dateTimeFormat=HH:mm:ss,SSS -Dtransitive=false -U -X"}"
    [ -n "${_local_repo}" ] && _options="${_options% } -Dmaven.repo.local=${_local_repo}"
    mvn `_mvn_settings "${_remote_repo}"` dependency:get -Dartifact=${_gav} ${_options}
}

function mvn-get-then-deploy() {
    local __doc__="Get a file with curl/mvn-get-file, then mvn deploy:deploy-file"
    local _gav="${1:-"junit:junit:4.12"}"
    local _get_repo="${2:-"$(_get_rm_url)repository/maven-group/"}"
    local _dep_repo="${3:-"$(_get_rm_url)repository/maven-snapshots/"}" # layout policy: strict may make request fail.
    local _is_snapshot="${4-"Y"}"
    local _file="$(mvn-get-file "${_gav}" "${_get_repo}")" || return $?
    if [ -n "${_file}" ]; then
        if [[ "${_is_snapshot}" =~ ^(y|Y) ]] && [[ ! "${_file}" =~ SNAPSHOT ]]; then
            mv ${_file} "$(basename ${_file} .jar)-SNAPSHOT.jar" || return $?
            _file="$(basename ${_file} .jar)-SNAPSHOT.jar"
            _gav="${_gav}-SNAPSHOT"
        fi
        mvn-dep-file "${_file}" "${_gav}" "${_dep_repo}"
    fi
}

alias mvnResolve='mvn -s $HOME/IdeaProjects/m2_settings.xml dependency:resolve'
function mvn-resolve() {
    local __doc__="Wrapper of mvn dependency:resolve (to resolve the dependencies)"
    # mvn devendency:resolve wrapper to use remote repo
    local _remote_repo="$1"
    local _local_repo="$2"
    local _options=""
    [ -n "${_local_repo}" ] && _options="${_options% } -Dmaven.repo.local=${_local_repo}"
    mvn `_mvn_settings "${_remote_repo}"` -Dorg.slf4j.simpleLogger.showDateTime=true -Dorg.slf4j.simpleLogger.dateTimeFormat=HH:mm:ss,SSS dependency:resolve ${_options} -U -X
}

# mvn devendency:tree wrapper to use remote repo (not tested)
function mvn-tree() {
    local __doc__="Wrapper of mvn dependency:tree (to display dependencies)"
    # maven/mvn resolve dependency only
    local _remote_repo="$1"
    local _local_repo="$2"
    local _options="-Dverbose"
    [ -n "${_local_repo}" ] && _options="${_options% } -Dmaven.repo.local=${_local_repo}"
    mvn `_mvn_settings "${_remote_repo}"` -Dorg.slf4j.simpleLogger.showDateTime=true -Dorg.slf4j.simpleLogger.dateTimeFormat=HH:mm:ss,SSS dependency:tree ${_options} -U -X
}

function _mvn_settings() {
    # -Dmaven.repo.remote=${_remote_repo} or -DremoteRepositories both is NOT working, so replacing settings.xml
    local _remote_repo="$1"
    local _settings_xml="$(find . -maxdepth 2 -name '*settings*.xml' -not -path "./.m2/*" -print | tail -n1)"
    if [ -z "${_settings_xml}" ] && [ -s "${HOME%/}/IdeaProjects/samples/runcom/m2_settings.xml" ]; then
        _settings_xml="./m2_settings.xml"
        cp ${HOME%/}/IdeaProjects/samples/runcom/m2_settings.xml ${_settings_xml} || return $?
    fi
    [ -z "${_settings_xml}" ] && return 1
    echo "Using ${_settings_xml}..." >&2
    if [ -n "${_remote_repo}" ]; then
        # TODO: this substitute is not good
        sed -i.bak -E "s@<url>http.+/(content|repository)/.+</url>@<url>${_remote_repo}</url>@1" ${_settings_xml}
    fi
    echo "-s ${_settings_xml}"
}

# basically same as npm init -y but adding lodash 4.17.4 :-)
function npmInit() {
    local _name="${1:-"lodash-vulnerable"}"
    local _ver="${2:-"1.0.0"}"
    mkdir "${_name}"
    cd "${_name}"
    cat << EOF > ./package.json
{
  "name": "${_name}",
  "version": "${_ver}",
  "description": "",
  "main": "index.js",
  "scripts": {
    "test": "echo \"Error: no test specified\" && exit 1"
  },
  "keywords": [],
  "author": "",
  "dependencies" : {
    "lodash": "4.17.4"
  },
  "license": "ISC"
}
EOF
    echo "npm install --package-lock-only"
}

alias npm-deploy='npmDeploy'
alias npmPublish='npmDeploy'
function npmDeploy() {
    local _repo_url="${1:-"$(_get_rm_url)repository/npm-hosted/"}"
    local _name="${2:-"lodash-vulnerable"}"
    local _ver="${3:-"1.0.0"}"
    if [ -s ./package.json ] && [ ! -s ./package.json.orig ]; then
        cp -v -p ./package.json ./package.json.orig
    elif [ ! -s ./package.json ]; then
        npmInit "${_name}" "${_ver}" || return $?
    fi
    cat ./package.json | python -c "import sys,json
a=json.loads(sys.stdin.read())
d={\"name\":\"${_name}\",\"version\":\"${_ver}\",\"publishConfig\":{\"registry\":\"${_repo_url}\"}}
a.update(d);f=open(\"./package.json\",\"w\")
f.write(json.dumps(a,indent=4,sort_keys=True));" || return $?
    if ! npm publish --registry "${_repo_url}" -ddd; then
        echo "npm publish failed. Trying npm login (NPM Bearer token required) ..."; sleep 2
        npm login --registry "${_repo_url}" || return $?
        npm publish --registry "${_repo_url}" -ddd || return $?
    fi
}

# Create a dummy npm tgz from the original tgz and publish if repo URL is given
#curl -O -L https://registry.npmjs.org/auditjs/-/auditjs-4.0.33.tgz
function npmDummyVer() {
    local _repo_url="${1}"
    local _orig_tgz="${2}"
    local _new_ver="${3}"
    local _new_name="${4}"  # Optional

    local _crt_dir="$(pwd)"
    [[ "${_orig_tgz}" =~ ([^/]+)-([^-]+)\.tgz ]] || return $?
    _pkg="${BASH_REMATCH[1]}"
    [ -z "${_new_name}" ] && _new_name="${_pkg}"
    _ver="${BASH_REMATCH[2]}"
    local _dir="${_new_name}"
    if [ ! -d "${_dir%/}" ]; then
        mkdir -v "${_dir}" || return $?
    fi
    tar -xf "${_orig_tgz}" -C "${_dir%/}/" || return $?
    grep -w "${_ver}" ${_dir%/}/package/package.json || return $?
    sed -i.bak 's/"version": "'${_ver}'"/"version": "'${_new_ver}'"/' ${_dir%/}/package/package.json || return $?
    sed -i.bak 's/"name": "'${_pkg}'"/"name": "'${_new_name}'"/' ${_dir%/}/package/package.json || return $?
    grep -w "${_new_ver}" ${_dir%/}/package/package.json || return $?
    mv -f -v ${_dir%/}/package/package.json.bak /tmp/
    # Below somehow does NOT work! somehow old version and old name remains
    #gunzip "${_new_name}-${_new_ver}.tgz"&& tar -uvf "${_new_name}-${_new_ver}.tar" package/package.json && gzip "${_new_name}-${_new_ver}.tar" && mv "${_new_name}-${_new_ver}.tar.gz" "${_new_name}-${_new_ver}.tgz" || return $?
    cd "${_dir%/}"
    tar -czf "${_crt_dir%/}/${_new_name}-${_new_ver}.tgz" package || return $?
    cd -
    if [ -n "${_repo_url%/}" ] && [[ "${_repo_url%/}" =~ ^(.+)/repository/([^/]+) ]]; then
        _url="${BASH_REMATCH[1]}"
        _repo_name="${BASH_REMATCH[2]}"
        curl -vf -u admin:admin123 -k "${_url%/}/service/rest/v1/components?repository=${_repo_name%/}" -H "accept: application/json" -H "Content-Type: multipart/form-data" -X POST -F "npm.asset=@${_crt_dir%/}/${_new_name}-${_new_ver}.tgz" || return $?
        # NPM repo doesn't support PUT: curl -v -u admin:admin123 -X PUT -k "${_repo_url%/}/${_new_name}/-/${_new_name}-${_new_ver}.tgz" -T "${_crt_dir%/}/${_new_name}-${_new_ver}.tgz" || return $?
    fi
}

function nuget-get() {
    local _pkg="$1" # Syncfusion.SfChart.WPF@19.2.0.62
    local _repo_url="${2:-"$(_get_rm_url)repository/nuget.org-proxy/index.json"}"
    local _save_to="${3}"  # NOTE: nuget.exe does not work with SSD with exFat
    local _ver=""
    if [[ "${_pkg}" =~ ^([^@]+)@([^ ]+)$ ]]; then
        _pkg="${BASH_REMATCH[1]}"
        _ver="-Version ${BASH_REMATCH[2]}"
    fi
    if [ -z "${_save_to%/}" ]; then
        _save_to="$(mktemp -d -t "nuget_")"
    fi
    eval nuget install ${_pkg} ${_ver} -Source ${_repo_url} -OutputDirectory ${_save_to} -NoCache -Verbosity Detailed || return $?
    ls -ltr ${_save_to%/}/ | tail -n5
}


### AI / ticket analysis related ########################################
function guessTicketNo() {
    local _maybe_ticketNo="$(basename "$PWD")"
    if [[ "${_maybe_ticketNo}" =~ ^([0-9][0-9][0-9][0-9][0-9][0-9])\-?[a-z]?$ ]]; then
        echo ${BASH_REMATCH[1]}
        return 0
    fi
    _maybe_ticketNo="$(basename "$(dirname "$PWD")")"
    if [[ "${_maybe_ticketNo}" =~ ^([0-9][0-9][0-9][0-9][0-9][0-9])\-?[a-z]?$ ]]; then
        echo "${BASH_REMATCH[1]}"
        return 0
    fi
    return 1
}

function _generatePrompt() {
    local _ticketNo="$1"
    local _ticket_json_file="JSON"
    if [ -z "${_ticketNo}" ]; then
        _ticketNo="$(guessTicketNo)"
    fi
    local _current_summary="the current issue including the date/time of the issue"
    if [ -n "${_ticketNo}" ]; then
        _ticket_json_file="./${_ticketNo}.json"
        if [ -s "./${_ticketNo}_ticket-score.txt" ]; then
            _current_summary="the current issue which is in ./${_ticketNo}_ticket-score.txt"
        fi
    fi
    local _response_md_file="./RESPONSE.md"
    echo "If exist, read the ticket journal ${_ticket_json_file} (or .pdf) and the previous investigate result ${_response_md_file}, then report your understanding of ${_current_summary} and how you investigate. **No actual investigation yet**."
}

## AI related
alias rag-query='BASE_DIR="/Users/hosako/Documents/sonatype" DB_PATH="/Users/hosako/Documents/sonatype/.lancedb" npx mcp-local-rag query'
function zg-query() {
    local _dir="/Users/hosako/Documents/sonatype"
    if cd "${_dir}"; then
        zg --preview detail "$@"
        cd -
    fi
}
#alias zg-idx-logs='zg index --embedding local/potion-retrieval-32m -g "*.log*" -g "*.json" -g "!_filtered/*"'
# TODO: add _filtered. Somehow single-quotes didn't work
#alias zg-idx-cfgs="zg index --embedding local/potion-retrieval-32m -g '*.yml' -g '*.yaml' -g '*.xml' -g '*.json' -g '*.properties'"
function zg-remote-idx-not-in-use() {
    # If you provide an argument, it targets that subfolder. Otherwise, it indexes the main cases folder.
    local path="${1-"."}"
    local remote_host="${2:-"${REMOTE_MAC}"}"  # Default to m5mac if no second argument is provided
    local log_file="./zg_index.out"
    if [ -z "${path}" ] || [ "${path}" == "." ]; then
        path="$(pwd)"
    fi
    if [ -z "${remote_host}" ]; then
        echo "Error: Remote host is not specified. Please provide a remote host as the second argument or set REMOTE_MAC." >&2
        return 1
    fi
    echo "Connecting to $remote_host to index '$path' ..." >&2
    # NOTE: if `.zvec-grep` is created from this PC, it contains the lock file of this PC.
    local cmd="/opt/homebrew/bin/zg --index --mode auto --embedding local/potion-retrieval-32m -g '*.yml' -g '*.yaml' -g '*.xml' -g '*.json' -g '*.properties'"
    ssh "$remote_host" 'bash -l -c "cd '$path' && nohup '${cmd}' >> '$log_file' 2>&1 &"'
    echo "Executed ${cmd} on $remote_host. Check $log_file for progress." >&2
}

function recommend_extra() {
    # If no '__spt-app_db_cache' directory under 3 depth sub directories, recommend to run extra indexing for AI search
    if ! find . -maxdepth 3 -type d -name "__spt-app_db_cache" | grep -q .; then
        echo "INFO: No '__spt-app_db_cache' directory found under 3 depth sub directories. It is recommended to run one of the followings." >&2
        cat <<'EOF'
#   spt-app-prewarm [--from "YYYY-MM-DD[ HH:MM:SS]"] [--to "YYYY-MM-DD[ HH:MM:SS]"]
#   spt-app-prewarm --time "YYYY-MM-DD HH:MM:SS" [--time-window-hours N]
EOF
        sleep 2
    fi
}

function recommend_zg_index() {
    echo "No longer used" ; return 0
    if [ -d ./.zvec-grep ]; then
        # From the current directory, check if any new files than .zvec-grep/manifest.json (it should be automatically updated)
        if ! find . -type f -newer ./.zvec-grep/manifest.json -not \( -path "./.zvec-grep/*" -o -path "./zg_index.out" \) | grep -q .; then
            echo ".zvec-grep is present and up-to-date. No need to run zg index." >&2
            return 0
        fi
        echo ".zvec-grep may be outdated." >&2
    else
        echo ".zvec-grep is missing." >&2
    fi

    local _recommended_cmd=""
    if type zg-remote-idx &>/dev/null; then
        _recommended_cmd="zg-remote-idx"
    elif type zg-idx-cfgs &>/dev/null; then
        _recommended_cmd="zg-idx-cfgs"
    fi

    if [ -z  "${_recommended_cmd}" ]; then
        echo "No recommended command found for indexing. Please ensure zg is installed and the appropriate function is defined." >&2
        return 1
    fi

    read -p "Would you like to run ${_recommended_cmd} in background? (y/n): " -n 1 -r
    echo # Move to a new line
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        echo "Starting ${_recommended_cmd} . Check ./zg_index.out ..."; sleep 2
        ${_recommended_cmd}
        sleep 3 # as remote one runs in background so need type to read the output.
    fi
}
#alias goose-app='/Applications/Goose.app/Contents/MacOS/Goose . &>/tmp/goose_$$.out & echo "Goose started. Log: /tmp/goose_$$.out" >&2'
alias claude-omlx='ANTHROPIC_BASE_URL="http://${REMOTE_AI_HOST}:8000" ANTHROPIC_AUTH_TOKEN="admin123" ANTHROPIC_DEFAULT_OPUS_MODEL="${LOCAL_AI_MODEL}" ANTHROPIC_DEFAULT_SONNET_MODEL="${LOCAL_AI_MODEL}" ANTHROPIC_DEFAULT_HAIKU_MODEL="${LOCAL_AI_MODEL}" API_TIMEOUT_MS=3000000 CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1 CLAUDE_CODE_DISABLE_UNKNOWN_MODEL_WINDOW_ENFORCEMENT=1 claude'    # CLAUDE_CODE_MAX_CONTEXT_TOKENS=128000
#alias claude-local='ANTHROPIC_AUTH_TOKEN=ollama ANTHROPIC_API_KEY="" ANTHROPIC_BASE_URL="http://localhost:11434" CLAUDE_CODE_MAX_CONTEXT_TOKENS=32768 claude --model gemma4:e4b-mlx'
function claude-ticket() {
    local _prompt="${1}"
    local _model="${2:-"${ANTHROPIC_DEFAULT_HAIKU_MODEL}"}"
    if [ -z "${_prompt}" ]; then
        _prompt="$(_generatePrompt)"
    fi
    # Replace '%s' with the ticket number can be guessed
    # How to check models: curl -sf "${ANTHROPIC_BASE_URL%/}/v1/models" -H "Authorization: Bearer ${ANTHROPIC_AUTH_TOKEN}"
    echo "Running claude-ticket with ${_model} first ..."
    sleep 1
    claude --model "${_model}" "${_prompt}" || return $?
}
function claude-omlx-ticket() {
    local _prompt="${1}"
    if [ -z "${_prompt}" ]; then
        _prompt="$(_generatePrompt)"
    fi
    echo "Running claude-omlx-ticket with ${LOCAL_AI_MODEL} and *Low* effort first ..."
    sleep 1
    # --disallowedTools "LSP"   # forgot what this was for
    claude-omlx --model "${LOCAL_AI_MODEL}" --effort "low" "${_prompt}" || return $?
}

# Ollama generates .codex/model.json, which contains model names (also .codex/ollama-launch.config.toml)
#alias codex-omlx='OMLX_API_KEY="admin123" codex -c model_provider="omlx" -c model_providers.omlx.name="oMLX" -c model_providers.omlx.base_url="http://${REMOTE_AI_HOST}:8000/v1" -c model_providers.omlx.env_key="OMLX_API_KEY" -c model_catalog_json="$HOME/IdeaProjects/samples/runcom/codex_local_model.json" -m Ornith-1.5-9B-MLX'
# --no-daemon is for avoiding "Cannot use the background server".
##alias codex-ticket='codex --no-daemon "Read the ticket json file and understand the history and the current status, then report what you are going to investigate (no actual investigation yet)"'
# To re-authenticate: codex mcp login atlassian
function codex-ticket() {
    local _prompt="${1}"
    local _model="${2:-"gpt-6-luna"}" #gpt-6.2-sol
    if [ -z "${_prompt}" ]; then
        _prompt="$(_generatePrompt)"
    fi
    echo "Running codex-ticket with *${_model}* (--no-daemon) first ..."
    sleep 1
    codex -m "${_model}" --sandbox workspace-write --no-daemon "${_prompt}"
}

function ai_cli() {
    # Ask plan first so that the session can be cleared then read the RESPONSE.md
    local _prompt="${1}"
    local _ticketNo="${2}"
    if [ -z "${_ticketNo}" ]; then
        _ticketNo="$(guessTicketNo)"
    fi
    if [ -z "${_prompt}" ]; then
        _prompt="$(_generatePrompt "${_ticketNo}")
After understanding the current status/issue, when you plan the next action, if \"local-rag\" MCP is available, use it to find any reusable knowledge. This could be outdated, so you may need to review if this knowledge is used during the troubleshooting.
Also, output the \"subagents\" plan if utilising subagents helps to investigate the issue more efficiently."
    fi
    local _local_model="${3:-"${LOCAL_AI_MODEL}"}"
    local _ai_provider="${4:-"${LOCAL_AI_PROVIDER}"}"   # mirai or mirai-local
    local _ai_cmd=""

    #if type goose &>/dev/null; then # && curl -s -f --max-time 1 -o /dev/null "${AI_LOCAL_URL_BASE}"
    if type pi &>/dev/null; then # && curl -s -f --max-time 1 -o /dev/null "${AI_LOCAL_URL_BASE}"
        # NOTE: require 'pi install npm:@rolemodel/pi-omlx' for autodiscovery of local AI model
        _ai_cmd="PI_WEB_TELEMETRY=0 DO_NOT_TRACK=1 PI_TELEMETRY=0 pi"
        if [ -n "${_local_model}" ]; then
            if [ -n "${_ai_provider}" ]; then
                _local_model="${_ai_provider%/}/${_local_model}"
            fi
            _ai_cmd="${_ai_cmd} --name ${_ticketNo} --model ${_local_model}"
        fi

        # Wondered the below may increase the context usage?
        #if [ -n "${_ticket_number}" ] && [ -s "./${_ticket_number}.json" ]; then
            #echo "Found ./${_ticket_number}.json, appending it to '@' ..." 1>&2
            #_ai_cmd="${_ai_cmd} @./${_ticket_number}.json"
        #fi
        #if [ -s "./RESPONSE.md" ]; then
            #echo "Found ./RESPONSE.md, appending it to '@' ..." 1>&2
            #_ai_cmd="${_ai_cmd} @./RESPONSE.md"
        #fi
        # Find the newest Log_tests_result.md file and append to the `pi` command with `@`
        #local _newest_md="$(find . -name "Log_tests_result.md" -size +0 -exec stat -f "%m %N" {} + | sort -n | tail -1 | cut -d' ' -f2-)"
        #if [ -s "${_newest_md}" ]; then
        #    #echo "Found ${_newest_md}, appending it to '@' ..." 1>&2
        #    _ai_cmd="${_ai_cmd} @${_newest_md}"
        #fi
    fi

    if [ -n "${_ai_cmd}" ]; then
        echo "Starting ${_ai_cmd} \"${_prompt}\"" 1>&2; sleep 2
        eval "${_ai_cmd} \"${_prompt}\""
        return $?
    fi
}


### Misc.   #############################################################
function nxrm3Scripting() {
    local _groovy_file="$1"
    local _nexus_url="$2"
    local _script_name="$3"
    local _args_str="$4"
    [ -z "${_script_name}" ] && _script_name="${_groovy_file%%.*}"
    local _groovy_json_str="$(if [ -f "${_groovy_file}" ]; then
        cat "${_groovy_file}"
    else
        echo "${_groovy_file}"
    fi | python -c "import sys,json;print(json.dumps(sys.stdin.read()))")" || return $?
    echo '{"name":"'${_script_name}'","content":'${_groovy_json_str}',"type": "groovy"}' > /tmp/${_script_name}.json || return $?
    if ! curl -f -D- -u admin:admin123 -X POST -H 'Content-Type: application/json' "${_nexus_url%/}/service/rest/v1/script" -d@/tmp/${_script_name}.json; then
        echo "May need to run below (or use -X DELETE)
    curl -D- -u admin:admin123 -X PUT -H 'Content-Type: application/json' ${_nexus_url%/}/service/rest/v1/script/${_script_name} -d@/tmp/${_script_name}.json"
        #curl -D- -u admin:admin123 -X DELETE "${_nexus_url%/}/service/rest/v1/script/${_script_name}"
        return 1
    fi
    if [ -n "${_args_str}" ]; then
        echo "${_args_str}" > /tmp/${FUNCNAME}_args.json || return $?
        # TODO: why need to use text/plain?
        curl -D- -u admin:admin123 -X POST -H 'Content-Type: text/plain' "${_nexus_url%/}/service/rest/v1/script/${_script_name}/run" -d@/tmp/${FUNCNAME}_args.json
    fi
}

#rg '".typeId": "script"' _filtered/db_job_details.json | extGroovy
function extGroovy() {
    sed "s/,$//" | while read -r _l;do echo "${_l}" | python -c "import sys,json;print(json.load(sys.stdin)['jobDataMap']['source'])" && echo "// --- end of script --- //" >&2; done
}

# Convert the DeadBlobsFinder result (deadBlobResult-YYYYMMDD-hhmmss.json) to a simple list
function nxrm3DBF2csv() {
    local _json_file="$1"
    python3 -c "import sys,json,re;js=json.load(open('${_json_file}'))
for k in js:
    for i in js[k]:
        print('\"%s\",\"%s\",\"%s\",\"%s\"' % (k, i[1], re.search(r'blob_ref:([^,\}]+)', i[0]).group(1), re.search(r'name=([^,\}]+)', i[0]).group(1)))"
}
#nxrm3DBF2csv deadBlobResult-20230707-220054.json | rg -o '[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}' | xargs -I {} blobpath {} "" "/data/nexus/blobs/default/content/"
#cat nxrm3DBF2list.out | awk '{print $1}' | sort | uniq | while read -r _repo; do rg "\"name\": \"${_repo}\"" --no-filename -g db_repos.json ; done
