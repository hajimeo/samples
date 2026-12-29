# The following lines were added by Docker Desktop to add commands to your PATH.
export PATH="$PATH:/Users/hosako/.docker/bin"
# End of Docker Desktop section.

# source /dev/stdin <<< "(curl https://raw.githubusercontent.com/hajimeo/samples/master/runcom/bash_profile.sh --compressed)"

# NOTE: for screen, .bashrc is needed, and in .bashrc, source .bash_profile
# An example of usage
#   ln -s $HOME/IdeaProjects/samples/runcom/bash_profile.sh $HOME/.bash_profile
#
export HISTTIMEFORMAT="%Y-%m-%d %T "

[ -s $HOME/.bashrc ] && source $HOME/.bashrc
[ -s $HOME/.bash_aliases ] && source $HOME/.bash_aliases
[ -s $HOME/.profile ] && source $HOME/.profile  # Using this file for host specific settings (not synced)

#eval "$(/opt/homebrew/bin/brew shellenv)" 
export HOMEBREW_PREFIX="/opt/homebrew";
export HOMEBREW_CELLAR="/opt/homebrew/Cellar";
export HOMEBREW_REPOSITORY="/opt/homebrew";
export HOMEBREW_NO_ANALYTICS=1;

export PATH="/opt/homebrew/bin:/opt/homebrew/sbin${PATH+:$PATH}";
export MANPATH="/opt/homebrew/share/man${MANPATH+:$MANPATH}:";
export INFOPATH="/opt/homebrew/share/info:${INFOPATH:-}";

# Below is ZSH command spelling correction
#setopt correct

# nuget/dotnet related
if [ -s "$HOME/Apps/dotnet/dotnet" ]; then
    DOTNET_ROOT=$HOME/Apps/dotnet
    #mkdir -v -p "$DOTNET_ROOT"
    #curl -O -J -L https://download.visualstudio.microsoft.com/download/pr/50ae4c83-5e38-4eba-b683-68313e7ed6f2/14a0ed0f807fc8ecf3f68cb3464016bc/dotnet-sdk-5.0.402-osx-x64.tar.gz
    #tar -vzxf "$(ls -1 dotnet-sdk-5.*-osx-x64.tar.gz | tail -n1)" -C "$DOTNET_ROOT"
    export PATH=${PATH%:}:${DOTNET_ROOT%/}
fi

# Go/Golang related
if which go &>/dev/null; then
    [ -z "${GOROOT}" ] && export GOROOT=/opt/homebrew/opt/go/libexec
    [[ ":$PATH:" != *":$PATH:$GOROOT/bin:"* ]] && export PATH=${PATH%:}:$GOROOT/bin
    #export GO111MODULE=off   # This is for keeping supporting older than 1.16
    [ -z "${GOPATH}" ] && export GOPATH=$HOME/go
    [[ ":$PATH:" != *":$GOPATH/bin:"* ]] && export PATH=${PATH%:}:$GOPATH/bin
fi

# Haskell related
if [ -d "$HOME/.local/bin" ]; then
    [[ ":$PATH:" != *":$PATH:$HOME/.local/bin:"* ]] && export PATH=${PATH%:}:$HOME/.local/bin
fi
type stack &>/dev/null && alias ghci="stack ghci"

# Kerberos client
if [ -s $HOME/krb5.conf ]; then
    [ -z "${KRB5_CONFIG}" ] && export KRB5_CONFIG=$HOME/krb5.conf
fi

# ripgrep(rg)
if [ -s $HOME/.rgrc ]; then
    [ -z "${RIPGREP_CONFIG_PATH}" ] && export RIPGREP_CONFIG_PATH=$HOME/.rgrc
fi

# Mac specific (so far python and Java)
if [ "$(uname)" = "Darwin" ]; then
    # Some older Mac, pip3 was not in the path, and below was the workaround
    #if [ -d /usr/local/Cellar/python/`python3 -V | cut -d " " -f 2`*/Frameworks/Python.framework/Versions/3.7/bin ]; then
    #    # Mac's brew installs pip in this directory and may not in the path
    #    export PATH=$(ls -d /usr/local/Cellar/python/`python3 -V | cut -d " " -f 2`*/Frameworks/Python.framework/Versions/3.7/bin):$PATH
    #fi
    # NOTE: This would no longer needed. Remove later
    # Use Brew one first (Using 3.7 for jupyter related dependency)
    #___python37bin="$(ls -1d /usr/local/Cellar/python@3.7/3.7*/bin | tail -n1)"
    #if [ -n "${___python37bin}" ]; then
    #    [[ ":$PATH:" != *":${___python37bin%/}:"* ]] && export PATH=${___python37bin%/}:${PATH#:}
    #elif [ -d $HOME/Library/Python/3.7/bin ]; then
    #    [[ ":$PATH:" != *":$HOME/Library/Python/3.7/bin:"* ]] && export PATH=$HOME/Library/Python/3.7/bin:${PATH#:}
    #fi
    if [ -d /usr/local/sbin ]; then
        # Intentionally adding at the beginning
        [[ ":$PATH:" != *":/usr/local/sbin:"* ]] && export PATH=${PATH%:}:/usr/local/sbin
    fi
    if [ -d $HOME/IdeaProjects/samples/python ]; then
        # Intentionally adding at the beginning
        if [ -z "$PYTHONPATH" ]; then
            export PYTHONPATH=$HOME/IdeaProjects/samples/python
        elif [[ ":$PYTHONPATH:" != *":$HOME/IdeaProjects/samples/python:"* ]]; then
            export PYTHONPATH=$HOME/IdeaProjects/samples/python:$PYTHONPATH
        fi
    fi

    # Java related (for java11 and java17)
    # If homebrew was used to install Java, check /opt/homebrew/bin/java
    # Truststore location: $(/usr/libexec/java_home)/lib/security/cacerts or $(/usr/libexec/java_home)/jre/lib/security/cacerts
    # To verify: -Djavax.net.debug=ssl,keymanager
    # At this moment, prefer java 17 first
    if [ -d "/opt/homebrew/opt/openjdk@17/libexec/openjdk.jdk/Contents/Home" ]; then
        [ -z "${NEXUSTOOLS_JAVA17_HOME}" ] && export NEXUSTOOLS_JAVA17_HOME="/opt/homebrew/opt/openjdk@17/libexec/openjdk.jdk/Contents/Home"
        [ -z "${JAVA_HOME_17}" ] && export JAVA_HOME_17="/opt/homebrew/opt/openjdk@17/libexec/openjdk.jdk/Contents/Home"
        [ -z "${JAVA_HOME}" ] && export JAVA_HOME="/opt/homebrew/opt/openjdk@17/libexec/openjdk.jdk/Contents/Home"
    fi
    if [ -e "/Users/hosako/.sdkman/candidates/java/21.0.8-zulu" ]; then
        [ -z "${JAVA_HOME_21}" ] && export JAVA_HOME_21="/Users/hosako/.sdkman/candidates/java/21.0.8-zulu"
    fi
    if [ -e "/Users/hosako/.sdkman/candidates/java/25.0.2-zulu" ]; then
        [ -z "${JAVA_HOME_25}" ] && export JAVA_HOME_25="/Users/hosako/.sdkman/candidates/java/25.0.2-zulu"
    fi
    if [ -d "/Library/Java/JavaVirtualMachines/zulu-8.jdk/Contents/Home" ]; then
        [ -z "${JAVA_HOME_8}" ] && export JAVA_HOME_8="/Library/Java/JavaVirtualMachines/zulu-8.jdk/Contents/Home"
        [ -z "${JAVA_HOME}" ] && export JAVA_HOME="/Library/Java/JavaVirtualMachines/zulu-8.jdk/Contents/Home"
    fi

    if [ -f /usr/libexec/java_home ]; then
        alias java11="export JAVA_HOME=\$(/usr/libexec/java_home -F -v 11)"
        alias java17="export JAVA_HOME=\$(/usr/libexec/java_home -F -v 17)"
        alias java21="export JAVA_HOME=\$(/usr/libexec/java_home -F -v 21)"
        alias java25="export JAVA_HOME=\$(/usr/libexec/java_home -F -v 25)"
        #[ -z "${JAVA_HOME}" ] && export JAVA_HOME=`/usr/libexec/java_home -v 1.8 2>/dev/null`

        if [ -z "${JAVA_HOME_11}" ]; then
            export JAVA_HOME_11=`/usr/libexec/java_home -F -v 11 2>/dev/null`
        fi
        if [ -z "${JAVA_HOME_17}" ]; then
            export JAVA_HOME_17=`/usr/libexec/java_home -F -v 17 2>/dev/null`
        fi
        if [ -z "${JAVA_HOME_21}" ]; then
            export JAVA_HOME_21=`/usr/libexec/java_home -F -v 21 2>/dev/null`
        fi
        if [ -z "${JAVA_HOME_25}" ]; then
            export JAVA_HOME_25=`/usr/libexec/java_home -F -v 25 2>/dev/null`
        fi
    fi


    # Docker related. Use "podman" first
    if type podman &>/dev/null; then
        #brew install podman
        #podman machine init --cpus 2 --disk-size 40 --memory 4096
        # To add my root CA: podman machine ssh, then add pem under /etc/pki/ca-trust/source/anchors/ and update-ca-trust
        alias pd-start='podman machine start'
    #elif type lima &>/dev/null; then
        # "limadocker" is the hostname defined in $HOME/.ssh/config
    #    export DOCKER_HOST=ssh://limadocker:60006
    #    alias lm-start='limactl start default'
    elif type docker-machine &>/dev/null; then
        alias dm-start='docker-machine start default && eval "$(docker-machine env default)" && docker-machine ssh default "echo \"$(docker-machine ip default) local.standalone.localdomain\" | sudo tee -a /etc/hosts"'
        [ -z "${DOCKER_HOST}" ] && docker-machine status default 2>/dev/null | grep -q "Running" && eval "$(docker-machine env default)"
        # To stop, docker-machine start default, then open a new shell
    fi

    #export DOCKER_DEFAULT_PLATFORM="linux/amd64"	# this cause segment fault with 'ssk docker'
fi

# NOTE: sdkman may setup GROOVY_HOME
export GROOVY_HOME=/opt/homebrew/opt/groovy/libexec

#THIS MUST BE AT THE END OF THE FILE FOR SDKMAN TO WORK!!!
#export SDKMAN_DIR="$HOME/.sdkman"
#[[ -s "$HOME/.sdkman/bin/sdkman-init.sh" ]] && source "$HOME/.sdkman/bin/sdkman-init.sh"

# The next line updates PATH for the Google Cloud SDK.
if [ -f '/Users/hosako/Apps/google-cloud-sdk/path.bash.inc' ]; then . '/Users/hosako/Apps/google-cloud-sdk/path.bash.inc'; fi

# The next line enables shell command completion for gcloud.
if [ -f '/Users/hosako/Apps/google-cloud-sdk/completion.bash.inc' ]; then . '/Users/hosako/Apps/google-cloud-sdk/completion.bash.inc'; fi

# Github Copilot CLI
#eval "$(gh copilot alias -- bash)"

# rust / cargo installation added the below
#. "$HOME/.cargo/env"
#eval "$(jenv init -)"

#test -e "${HOME}/.iterm2_shell_integration.bash" && source "${HOME}/.iterm2_shell_integration.bash" || true

export RIPGREP_CONFIG_PATH=$HOME/.rgrc

# uv
export PATH="/Users/hosako/.local/bin:$PATH"
# bun
export BUN_INSTALL="$HOME/.bun"
export PATH="$BUN_INSTALL/bin:$PATH"
