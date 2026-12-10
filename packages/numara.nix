{ pkgs, ... }:

let
  numara = pkgs.writeShellApplication {
    name = "numara";
    runtimeInputs = with pkgs; [ curl jq coreutils findutils ];
    text = ''
      dir="''${XDG_DATA_HOME:-$HOME/.local/share}/numara"
      mkdir -p "$dir"
      api="https://api.github.com/repos/bornova/numara-calculator/releases/latest"

      # Check for a newer release; skipped silently if offline or rate-limited
      if release=$(curl -fsSL --max-time 5 "$api"); then
        tag=$(jq -r .tag_name <<<"$release")
        url=$(jq -r '[.assets[]
          | select(.name | test("\\.AppImage$"; "i"))
          | select(.name | test("arm|aarch"; "i") | not)]
          | .[0].browser_download_url // empty' <<<"$release")

        if [ -n "$url" ] && [ ! -f "$dir/Numara-$tag.AppImage" ]; then
          # Download to a temp name first so an interrupted download
          # can never be mistaken for a valid install
          if curl -fL "$url" -o "$dir/Numara-$tag.AppImage.part"; then
            mv "$dir/Numara-$tag.AppImage.part" "$dir/Numara-$tag.AppImage"
            chmod +x "$dir/Numara-$tag.AppImage"
            # Remove old versions only after the new one is in place
            find "$dir" -name 'Numara-*.AppImage' ! -name "Numara-$tag.AppImage" -delete
          else
            rm -f "$dir/Numara-$tag.AppImage.part"
          fi
        fi
      fi

      shopt -s nullglob
      files=("$dir"/Numara-*.AppImage)
      if [ "''${#files[@]}" -eq 0 ]; then
        echo "No Numara AppImage available (offline on first run?)" >&2
        exit 1
      fi

      exec "''${files[0]}" --ozone-platform-hint=auto "$@"
    '';
  };

  numaraDesktop = pkgs.makeDesktopItem {
    name = "numara";
    desktopName = "Numara";
    comment = "Notepad calculator";
    exec = "numara";
    icon = "accessories-calculator";   # added
    categories = [ "Utility" ];        # removed "Calculator"
  };
in
{
  programs.appimage = {
    enable = true;
    binfmt = true;
  };

  environment.systemPackages = [ numara numaraDesktop ];
}
