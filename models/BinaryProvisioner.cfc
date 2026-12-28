/**
 * Finds the cbcloudscraper executable.
 *
 * The executable ships inside the module package, in bin/<platform>. `box install` delivers it
 * with the rest of the module. Only a Windows executable ships today.
 *
 * An application can set binaryPath to use a different executable, such as one it built for
 * another operating system.
 */
component singleton accessors="true" {

	property name="settings" inject="coldbox:moduleSettings:cbcloudscraper";

	/** The module's root folder. Empty means the folder of the /cbcloudscraper mapping. */
	property name="moduleRoot" default="";

	/**
	 * Return the full path to the executable.
	 *
	 * Throw cbcloudscraper.BinaryUnavailable when no executable is found.
	 */
	string function ensureBinary(){
		// Use binaryPath first because the application provided that executable directly.
		var explicitPath = settings.binaryPath ?: "";
		if ( len( explicitPath ) ) {
			if ( fileExists( explicitPath ) ) {
				return explicitPath;
			}
			throw(
				type    = "cbcloudscraper.BinaryUnavailable",
				message = "The configured binaryPath does not exist.",
				detail  = "binaryPath is set to '" & explicitPath & "' but no file is there. Point it at the cbcloudscraper executable, or clear binaryPath to use the executable that ships with the module."
			);
		}

		var isWindows   = findNoCase( "Windows", server.os.name ) > 0;
		var bundledPath = bundledBinaryPath();
		if ( fileExists( bundledPath ) ) {
			return bundledPath;
		}

		if ( isWindows ) {
			throw(
				type    = "cbcloudscraper.BinaryUnavailable",
				message = "The cbcloudscraper executable is missing from the module.",
				detail  = "No file was found at '" & bundledPath & "'. The module package is incomplete. Run 'box install cbcloudscraper --force' to install it again. In a source checkout, build the executable with build\build-binary.ps1."
			);
		}
		throw(
			type    = "cbcloudscraper.BinaryUnavailable",
			message = "The module ships an executable for Windows only.",
			detail  = "No file was found at '" & bundledPath & "'. Build the executable for this operating system and set the 'binaryPath' module setting to its full path."
		);
	}

	/**
	 * Return the path where the module's own executable belongs on this operating system. Each
	 * operating system has its own folder under bin.
	 */
	private string function bundledBinaryPath(){
		var root = len( variables.moduleRoot ?: "" ) ? variables.moduleRoot : expandPath( "/cbcloudscraper" );
		root     = reReplace( replace( root, "\", "/", "all" ), "/+$", "" );

		var osName = server.os.name;
		if ( findNoCase( "Windows", osName ) ) {
			return root & "/bin/win64/cbcloudscraper.exe";
		}
		if ( findNoCase( "Mac", osName ) || findNoCase( "Darwin", osName ) ) {
			return root & "/bin/mac/cbcloudscraper";
		}
		return root & "/bin/linux64/cbcloudscraper";
	}

}
