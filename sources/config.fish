# "inspired" by Derek Taylor (DistroTube)

# format script with `fish_indent --write your_script.fish`

### EXPORT ###
set fish_greeting # Supresses fish's intro message
set -x EDITOR nvim

### LESS / PAGER
### options live in $LESS so they apply to every less invocation,
### including manual pipes like `jq -C . | less` (not only PAGER users).
### -R colors, -S chop long lines, -F quit if fits one screen, -i smart-case search
set -x LESS "-R -S -F -i"

### "nvim" as manpager
#set -x MANPAGER "nvim +Man!"
set -x MANPAGER less
set -x PAGER less

# review this
# https://unix.stackexchange.com/questions/267885/how-do-i-scale-i3-window-manager-for-my-hidpi-display
set -x GDK_SCALE 2

### ALIASES ###
# navigation
alias ..='cd ..'
alias ...='cd ../..'
alias .3='cd ../../..'
alias .4='cd ../../../..'
alias .5='cd ../../../../..'

### git
alias gs='git status'
alias gd='git diff'
alias gst='git diff --staged'

### copy-paste
alias pbcopy='xclip -selection clipboard'
alias pbpaste='xclip -selection clipboard -o'

# vim and emacs
alias vim='nvim'

# golang ENVs
go env -w GOPATH=/home/slash3b/go-pkgs

# BROWSER is specific to pprof selection of browser
# when doing go tool pprof -http=:8080
set -x BROWSER xdg-open

# PATHs management
# you need to set this up if using private repositories,
# otherwise go get will hit public services only attempting to fetch package info
# https://sum.golang.org/lookup/github.com/private_org/repo_name@v1.5.0
# go env -w GOPRIVATE=github.com/org_name

# note: good way to set machine specific config in /home/slash3b/.config/fish/conf.d/config.fish

set -Ua fish_user_paths "$HOME/go/bin"
set -Ua fish_user_paths "$HOME/go-pkgs/bin"
set -Ua fish_user_paths "$HOME/.local/bin"
set -Ua fish_user_paths "$HOME/.cargo/bin"

# direnv 
# trigger direnv at prompt, and on every arrow-based directory change (default)
set -g direnv_fish_mode eval_on_arrow

# direnv fish config 
direnv hook fish | source

# https://github.com/ivakyb/fish_ssh_agent
fish_ssh_agent

# temporary
ssh-add -q

# from mitchelh
if isatty
    set -x GPG_TTY (tty)
end

##### FUNCTIONS

function godoc
    go doc -all $argv | cat -n
end

function tempy
    set -l tmp_dir (mktemp -d)
    and cd $tmp_dir
end

function tempygo
    tempy
    go mod init (basename (pwd))
    echo "package main

func main() {
    println(`hello`)
}" >main.go
    vim main.go
end

function tempyc
    tempy
    echo "#include <stdio.h>

int main(void) {
    printf(\"hello C\n\");
}" >main.c
    vim main.c
end

# goget function will attempt to download golang version
# then in case of a success it will nuke an entire go installation 
# and replace with downloaded one.
function goget
    if test (count $argv) -lt 1
        echo "go version is required"
        return 1
    end

    # copy first argument
    set -l goversion $argv[1]

    if not string match -q "go*" $goversion
        set goversion "go$goversion"
    end

    set_color green
    # fish uses 1-based indexing, so position 3 skips the first 2 characters
    echo "Requested golang version:" (string sub -s 3 $goversion)
    # echo $goversion
    set_color normal


    set -l dlfile "/home/slash3b/Downloads/$goversion.linux-amd64.tar.gz"
    set -l dllink "https://go.dev/dl/$goversion.linux-amd64.tar.gz"

    if test -e $dlfile
        echo "$dlfile already downloaded"
    else
        wget --quiet --spider $dllink
        if test $status -ge 1
            echo "error, no such version exists: $dllink"

            return 1
        end

        set_color green
        printf "\ndownloading $dllink\n"
        set_color normal

        # download it to tmp
        wget --output-document /tmp/source $dllink

        if test $status -ge 1
            echo "failed to download $dllink"

            rm -f $dlfile

            return 0
        end

        # move to Downloads
        mv /tmp/source $dlfile
    end

    # safe to delete current go

    echo "deleting existing go...."

    rm -rf /home/slash3b/go

    echo "unpacking $goversion..."

    tar -C /home/slash3b/ -xzf $dlfile
    if test $status -ge 1
        echo "failed to unpack $dlfile"

        return
    end

    set_color green

    echo "installed $goversion!"

end

# switch i3 color theme: `i3theme` lists, `i3theme graphite` applies
function i3theme
    set -l dir ~/.config/i3/themes
    if test (count $argv) -eq 0
        echo "current: "(basename (readlink ~/.config/i3/theme.conf) .conf)
        for f in $dir/*.conf
            echo "  "(basename $f .conf)
        end
        return
    end
    if not test -f $dir/$argv[1].conf
        echo "no such theme: $argv[1]"
        return 1
    end
    ln -sfn $dir/$argv[1].conf ~/.config/i3/theme.conf
    and i3-msg -q restart
end
