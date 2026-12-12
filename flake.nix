{
  description = "Cu's Nixvim with configurations!";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs?ref=nixos-unstable";
    nixvim.url = "github:nix-community/nixvim";
    agdalicious = {
      url = "github:CuSO4Deposit/agdalicious/9218103436885c1b2214e414d27b271b98a13a6e";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nur-packages = {
      url = "github:CuSO4Deposit/nur-packages";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.pre-commit-hooks.follows = "pre-commit-hooks";
    };
    pre-commit-hooks.url = "github:cachix/git-hooks.nix";
  };

  outputs =
    {
      self,
      flake-parts,
      nixpkgs,
      nixvim,
      ...
    }@inputs:
    flake-parts.lib.mkFlake { inherit inputs; } {
      systems = [
        "aarch64-darwin"
        "aarch64-linux"
        "x86_64-darwin"
        "x86_64-linux"
      ];
      perSystem =
        { pkgs, system, ... }:
        let
          config = import ./config {
            inherit pkgs;
            racketLanguageServer = inputs.nur-packages.packages.${system}.racket-language-server;
            agdaliciousNvim = inputs.agdalicious.packages.${system}.agdalicious-nvim;
          };
          nixvim' = nixvim.legacyPackages."${system}";
          nvim = nixvim'.makeNixvim config;
        in
        {
          checks = {
            pre-commit-check = inputs.pre-commit-hooks.lib.${system}.run {
              src = ./.;
              hooks = {
                nixfmt.enable = true;
              };
            };
          };
          devShells = {
            default = pkgs.mkShell {
              inherit (self.checks.${system}.pre-commit-check) shellHook;
              buildInputs = self.checks.${system}.pre-commit-check.enabledPackages;
            };
          };
          packages = {
            inherit nvim;
            default = nvim;
          };
        };
    };
}
