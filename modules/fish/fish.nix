{ pkgs, ... }:

{

  programs.fish = {
    enable = true;
    interactiveShellInit = ''
        function sst
          ssh -t $argv "tmux a || tmux"
        end
        set -g fish_greeting ""

        set -g hydro_symbol_start "$(set_color -o normal)$(prompt_hostname)$(set_color --reset):"

        # add zmx session to prompt
        functions -c fish_prompt _original_fish_prompt 2>/dev/null
        function fish_prompt --description 'Write out the prompt'
          if set -q ZMX_SESSION
            echo -n "[$ZMX_SESSION] "
          end
          _original_fish_prompt
        end

        # zmx env restore
        function _zmx_env_hook --on-event fish_prompt
          if test -n "$ZMX_SESSION"
            for line in (zmx print-env .)
              if string match -q -- "-*" $line
                set -e (string sub -s 2 -- $line)
              else
                set -gx (string split -m 1 "=" -- $line)
              end
            end
          end
        end

        # restore rex workspaces
        function rex --description 'ssh into rex and open zmx sessions in kitty, two per
 workspace'
           set -l names one two three four
           set -l wss 2 2 3 3
           for i in (seq (count $names))
               set -l p0 (niri msg -j windows | grep -o '"id"' | count)
               niri msg action spawn -- kitty ssh -t rex zmx a $names[$i]
               while test (niri msg -j windows | grep -o '"id"' | count) -le $p0
                   sleep 0.1
               end
               niri msg action move-column-to-workspace $wss[$i]
           end
         end
      '';
    shellAbbrs = {
      nef = ''ne fleeting "'';
      net = ''ne task "'';
      nes = "ne --subdir shared";
      new = ''ne --subdir 'work' 'work_daily' "Work Daily Note $(date +%F)"'';
    };
  };

  # fish cant be our login shell, since it makes systemd recovery mode and other things like that
  # puke (TODO: test & confirm that we actually still need this)
  users.defaultUserShell = pkgs.bash;
  programs.bash = {
    interactiveShellInit = ''
      # "check if parent process is not fish" && "make nested shells work properly"
      if grep -qv "fish\|nix-shell" /proc/$PPID/comm && [[ $SHLVL == [12] ]]; then
          # set $SHELL for better integration with programs like nix shell, tmux, etc.
          SHELL=${pkgs.fish}/bin/fish exec fish
      fi
    '';
  };

  # okay, ~one~ two plugins. nothing crazy
  environment.systemPackages = [
    pkgs.fishPlugins.bass # wrap bash commands with fish
    pkgs.fishPlugins.hydro # simple prompt
  ];
}
