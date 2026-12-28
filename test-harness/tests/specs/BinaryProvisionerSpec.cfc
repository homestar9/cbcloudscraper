/**
 * Tests BinaryProvisioner.
 *
 * The tests point the provisioner at a temporary module folder, so they do not need the built
 * executable. They cover a custom executable path and the executable that ships with the module.
 */
component extends="coldbox.system.testing.BaseTestCase" appMapping="root" {

	function beforeAll(){
		super.beforeAll();
	}

	function afterAll(){
		super.afterAll();
	}

	function run(){
		// The folder and file name the provisioner looks for on this operating system.
		var osName       = server.os.name;
		var relativePath = "bin/linux64/cbcloudscraper";
		if ( findNoCase( "Windows", osName ) ) {
			relativePath = "bin/win64/cbcloudscraper.exe";
		} else if ( findNoCase( "Mac", osName ) || findNoCase( "Darwin", osName ) ) {
			relativePath = "bin/mac/cbcloudscraper";
		}

		describe( "BinaryProvisioner", function(){
			var provisioner = "";
			var settings    = "";
			var savedPath   = "";
			var fakeRoot    = "";

			beforeEach( function(){
				provisioner = getInstance( "BinaryProvisioner@cbcloudscraper" );
				settings    = getInstance( dsl = "coldbox:moduleSettings:cbcloudscraper" );
				savedPath   = settings.binaryPath;

				// Use an empty temporary folder as the module root. directoryCreate() with extra
				// arguments does not compile on Adobe ColdFusion, so use java.io.File.mkdirs().
				fakeRoot = replace( getTempDirectory(), "\", "/", "all" );
				fakeRoot = reReplace( fakeRoot, "/$", "" ) & "/cbcs-root-" & createUUID();
				createObject( "java", "java.io.File" ).init( javacast( "string", fakeRoot ) ).mkdirs();
				provisioner.setModuleRoot( fakeRoot );
			} );

			afterEach( function(){
				// The provisioner and the settings are shared. Restore them for later tests.
				settings.binaryPath = savedPath;
				provisioner.setModuleRoot( "" );
				if ( directoryExists( fakeRoot ) ) {
					directoryDelete( fakeRoot, true );
				}
			} );

			it( "returns an explicitly configured binary that exists", function(){
				var fake = fakeRoot & "/custom.exe";
				fileWrite( fake, "not a real binary" );
				settings.binaryPath = fake;
				expect( provisioner.ensureBinary() ).toBe( fake );
			} );

			it( "throws when the explicit binary path does not exist", function(){
				settings.binaryPath = fakeRoot & "/nope/cbcloudscraper.exe";
				expect( function(){
					provisioner.ensureBinary();
				} ).toThrow( type = "cbcloudscraper.BinaryUnavailable" );
			} );

			it( "returns the binary that ships with the module", function(){
				var bundled = fakeRoot & "/" & relativePath;
				createObject( "java", "java.io.File" )
					.init( javacast( "string", getDirectoryFromPath( bundled ) ) )
					.mkdirs();
				fileWrite( bundled, "not a real binary" );
				settings.binaryPath = "";
				expect( provisioner.ensureBinary() ).toBe( bundled );
			} );

			it( "throws when the module has no binary", function(){
				settings.binaryPath = "";
				expect( function(){
					provisioner.ensureBinary();
				} ).toThrow( type = "cbcloudscraper.BinaryUnavailable" );
			} );
		} );
	}

}
