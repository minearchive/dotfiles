{ ... }:
{
  programs.fish = {
    enable = true;
    shellAliases.ssh = "env TERM=xterm-256color ssh";
    # direnv's own hook (share/fish/vendor_conf.d/direnv.fish) is shadowed by
    # the merged home-manager profile and, in upstream 2.38, breaks completions
    # for the rest of the session. Defined here instead; see
    # notes/direnv-fish-completions.md.
    interactiveShellInit = ''
      set -g fish_greeting

      if type -q direnv
          function __direnv_export_eval --on-event fish_prompt
              direnv export fish | source
              __direnv_update_fish_complete_path

              if test "$direnv_fish_mode" != disable_arrow
                  function __direnv_cd_hook --on-variable PWD
                      if test "$direnv_fish_mode" = eval_after_arrow
                          set -g __direnv_export_again 0
                      else
                          direnv export fish | source
                          __direnv_update_fish_complete_path
                      end
                  end
              end
          end

          function __direnv_export_eval_2 --on-event fish_preexec
              if set -q __direnv_export_again
                  set -e __direnv_export_again
                  direnv export fish | source
                  __direnv_update_fish_complete_path
                  echo
              end

              functions --erase __direnv_cd_hook
          end

          # Never assign fish_complete_path: fish then forgets every completion
          # it autoloaded so far, so source the new directories' files instead.
          function __direnv_update_fish_complete_path
              for dir in $XDG_DATA_DIRS
                  test -n "$dir"; or continue
                  set -l completions_dir (string replace -r '([^/])/$' '$1' -- $dir)/fish/vendor_completions.d
                  contains -- $completions_dir $fish_complete_path; and continue
                  contains -- $completions_dir $__direnv_fish_complete_paths; and continue
                  test -d "$completions_dir"; or continue
                  for file in $completions_dir/*.fish
                      test -f "$file"; or continue
                      source "$file"
                  end
                  set -ga __direnv_fish_complete_paths $completions_dir
              end
          end
      end
    '';
    functions = {
      tex = {
        body = ''
          if test -z "$argv[1]"
              echo "Usage: tex 'e^{i\pi} + 1 = 0'"
              return 1
          end

          set -l encoded (printf "%s" "$argv[1]" | python3 -c "import urllib.parse, sys; print(urllib.parse.quote('\\\\dpi{300} \\\\color{white} ' + sys.stdin.read()))")

          curl -s "https://latex.codecogs.com/png.latex?$encoded" | kitten icat --stdin yes
        '';
      };
      typ = {
        body = ''
                    if test -z "$argv[1]"
                        echo "Usage: typ 'e^(i pi) + 1 = 0'"
                        return 1
                    end

                    set -l tmpdir (mktemp -d /tmp/typst_XXXXXX)
                    printf "#set page(width: auto, height: auto, margin: 10pt, fill: none)
          #set text(fill: white, size: 20pt)
          \$ %s \$" "$argv[1]" > "$tmpdir/f.typ"

                    typst compile "$tmpdir/f.typ" "$tmpdir/f.png" --ppi 300

                    echo $tmpdir

                    set -l out (command ls "$tmpdir"/f*.png 2>/dev/null | head -1)
                    if test -n "$out"
                        cat "$out" | kitten icat --stdin yes
                    else
                        echo "Error: Failed to render Typst formula. Make sure 'typst' is installed."
                    end
                    rm -rf "$tmpdir"
        '';
      };
    };
  };

  home.file.".bashrc" = {
    text = ''
            function tex() {
                if [ -z "$1" ]; then
                    echo "Usage: tex 'e^{i\pi} + 1 = 0'"
                    return 1
                fi
                local encoded=$(printf "%s" "$1" | python3 -c "import urllib.parse, sys; print(urllib.parse.quote('\\\\dpi{300} \\\\color{white} ' + sys.stdin.read()))")
                curl -s "https://latex.codecogs.com/png.latex?''${encoded}" | kitten icat --stdin yes
            }
            function typ() {
                if [ -z "$1" ]; then
                    echo "Usage: typ 'e^(i pi) + 1 = 0'"
                    return 1
                fi
                local tmpdir=$(mktemp -d /tmp/typst_XXXXXX)
                printf "#set page(width: auto, height: auto, margin: 10pt, fill: none)
      #set text(fill: white, size: 20pt)
      \$ %s \$" "$1" > "$tmpdir/f.typ"
                typst compile "$tmpdir/f.typ" "$tmpdir/f.png" --ppi 300
                local out=$(ls "$tmpdir"/f*.png 2>/dev/null | head -1)
                if [ -n "$out" ]; then
                    cat "$out" | kitten icat --stdin yes
                else
                    echo "Error: Failed to render Typst formula. Make sure 'typst' is installed."
                fi
                rm -rf "$tmpdir"
            }
    '';
  };
}
