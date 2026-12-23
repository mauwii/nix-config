{
  lib,
  osConfig,
  pkgs,
  ...
}:
let
  version = "7.0.1";
  release =
    file: hash:
    pkgs.fetchurl {
      url = "https://raw.githubusercontent.com/invoke-ai/InvokeAI/v${version}/${file}";
      inherit hash;
    };
  wheel = "invokeai-${version}-py3-none-any.whl";
  # upstream's lock pins every dependency by hash, as its launcher installs them; the wheel brings the built web UI
  project = pkgs.linkFarm "invokeai-${version}" {
    "pyproject.toml" = release "pyproject.toml" "sha256-J+qnyCcREy0mXLw6Lh/K9sAwL2FpAMawR5fkKXStuWU=";
    "uv.lock" = release "uv.lock" "sha256-74V6zfI3ukAlFVYG5YrQNVSYTLOlgPb3ClnFzrH/3jw=";
    ${wheel} = pkgs.fetchurl {
      url = "https://files.pythonhosted.org/packages/py3/i/invokeai/${wheel}";
      hash = "sha256-y4tayoCwKrfk5eCsvJr5BFGbDIpTGaopSqALlgjp68o=";
    };
  };
  # neither in nixpkgs nor in Homebrew; uv builds the environment on the first start and after a version change
  invokeai = pkgs.writeShellScriptBin "invokeai" ''
    set -e
    export UV_PROJECT_ENVIRONMENT="''${XDG_CACHE_HOME:-$HOME/.cache}/invokeai/venv"
    # inexact, or every start would remove the wheel installed below
    uv sync --project ${project} --frozen --inexact --no-install-project --no-dev --managed-python
    uv pip install --python "$UV_PROJECT_ENVIRONMENT" --no-deps ${project}/${wheel}

    # models, images and database; InvokeAI writes its invokeai.yaml there, these variables win over it
    export INVOKEAI_ROOT="''${XDG_DATA_HOME:-$HOME/.local/share}/invokeai"
    # no sign-in: it only listens on 127.0.0.1
    export INVOKEAI_MULTIUSER=false
    # shares 48 GB with Splash and LM Studio: no second copy of loaded models, and free them after 10 idle minutes
    export INVOKEAI_KEEP_RAM_COPY_OF_WEIGHTS=false
    export INVOKEAI_MODEL_CACHE_KEEP_ALIVE_MIN=10
    # as upstream's launcher: operations that torch lacks on the Apple GPU run on the CPU
    export PYTORCH_ENABLE_MPS_FALLBACK=1
    exec "$UV_PROJECT_ENVIRONMENT/bin/invokeai-web" "$@"
  '';
in
{
  # kronos lacks the RAM
  home.packages = lib.mkIf (osConfig.networking.hostName == "atlas") [ invokeai ];
}
