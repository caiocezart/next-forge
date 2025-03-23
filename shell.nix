{ pkgs ? import <nixpkgs> {} }:

let
  # Use Node.js 20
  nodejs = pkgs.nodejs_20;
in

pkgs.mkShell {
  buildInputs = with pkgs; [
    # Core dependencies
    nodejs
    nodePackages.pnpm
    # turbo
    
    # Development tools
    nodePackages.typescript
    nodePackages.typescript-language-server
    
    # utilities
    watchman       # For file watching
    
    # System dependencies
    #pkg-config
    #openssl
    
    # Git tools
    git
    gh            # GitHub CLI
  ] 
  # Add macOS-specific dependencies if on Darwin (macOS)
  ++ pkgs.lib.optionals pkgs.stdenv.isDarwin [
    pkgs.darwin.apple_sdk.frameworks.CoreServices
    pkgs.darwin.apple_sdk.frameworks.CoreFoundation
  ];
  
  shellHook = ''
    # Setup environment variables
    export PATH="$PWD/node_modules/.bin:$PATH"
    export NEXT_TELEMETRY_DISABLED=1
      
    # Fix for Windows/WSL path issues with Node.js if in WSL
    if grep -q Microsoft /proc/version 2>/dev/null; then
      export WSLENV=NODE_OPTIONS
    fi

    # Function to check if dependencies need to be installed
    check_and_install_deps() {
      local dir="$1"
      if [ -f "$dir/package.json" ] && [ ! -d "$dir/node_modules" ]; then
        echo "Installing dependencies in $dir..."
        (cd "$dir" && pnpm i)
      fi
    }

    # Install root dependencies if needed
    check_and_install_deps "."

    # Install dependencies for all apps
    if [ -d "apps" ]; then
      for app in apps/*; do
        if [ -d "$app" ]; then
          check_and_install_deps "$app"
          # Generate Prisma client if needed
          if [ -f "$app/prisma/schema.prisma" ]; then
            echo "Generating Prisma client for $app..."
            (cd "$app" && pnpm prisma generate)
          fi
        fi
      done
    fi

    # Install dependencies for all packages
    if [ -d "packages" ]; then
      for pkg in packages/*; do
        if [ -d "$pkg" ]; then
          check_and_install_deps "$pkg"
        fi
      done
    fi

    # Install mintlify globally
    export PNPM_HOME="$PWD/node_modules/.bin"
    pnpm i --global mintlify
  '';
  
  # Environment variables
  LANG = "en_US.UTF-8";
  EDITOR = "cursor";  # Set your preferred editor
}