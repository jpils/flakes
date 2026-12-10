{
	description = "CUDA C++ development environment";

	inputs = {
		nixpkgs.url = "github:NixOS/nixpkgs/nixos-25.11";
	};

	outputs = { self, nixpkgs }: let
		system = "x86_64-linux";

		pkgs = import nixpkgs {
			inherit system;
			config.allowUnfree = true;
		};

		cuda = pkgs.cudaPackages_12_9;
	in {
		devShells.${system}.default =
			(pkgs.mkShell.override {
				stdenv = cuda.backendStdenv;
			}) {
				packages = with pkgs; [
					clang-tools
					# Build tools
					cmake
					ninja
					gnumake
					pkg-config

					# CUDA compiler and debugging
					cuda.cuda_nvcc
					cuda.cuda_gdb
					cuda.cuda_sanitizer_api
				];

				buildInputs = [
					cuda.cuda_cudart
					cuda.cuda_cccl
				];

				# GTX 1080 Ti
				CUDAARCHS = "61";
				CUDA_PATH = "${cuda.cudatoolkit}";

				shellHook = ''
		  # Expose Gentoo's NVIDIA driver libraries
		  driver_dir="$PWD/.cuda-driver"
		  mkdir -p "$driver_dir"

		  while read -r name path; do
			ln -sf "$path" "$driver_dir/$name"
		  done < <(
			/sbin/ldconfig -p | awk '
			  /x86-64/ &&
			  $1 ~ /^(libcuda|libnvidia-).*\.so/ {
				print $1, $NF
			  }
			'
		  )

		  export LD_LIBRARY_PATH="$driver_dir:${pkgs.lib.makeLibraryPath [
						cuda.cuda_cudart
					]}:$LD_LIBRARY_PATH"

		  echo "CUDA development environment"
		  nvcc --version
				'';
			};

		formatter.${system} = pkgs.alejandra;
	};
}
