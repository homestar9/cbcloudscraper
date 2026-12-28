/**
 * Contract tests against real sites that block cfhttp with a Cloudflare challenge.
 *
 * Each test sends the same GET twice. cfhttp must get the Cloudflare challenge page (403), and
 * the module must get the real page (200). This proves the module does what cfhttp cannot.
 *
 * These tests depend on other people's sites, so they are not part of the normal test run or a
 * release. Start a test server, then run them when the helper or its libraries change:
 *
 * box run-script test:contract
 *
 * A failure on the cfhttp half means the site stopped blocking cfhttp. The site no longer proves
 * anything, so replace it. A failure on the module half means the helper can no longer get past
 * that site's protection.
 *
 * The tests need the built Windows helper and are skipped without it. They are also skipped on
 * BoxLang. Its HTTP client is not blocked by these sites (checked 2026-12-28), so the cfhttp
 * half cannot pass there. Adobe ColdFusion and Lucee are blocked.
 */
component extends="coldbox.system.testing.BaseTestCase" appMapping="root" {

	function beforeAll(){
		super.beforeAll();
	}

	function afterAll(){
		super.afterAll();
	}

	function run(){
		var hasBinary = fileExists( expandPath( "/cbcloudscraper/bin/win64/cbcloudscraper.exe" ) );
		var canRun    = hasBinary && !structKeyExists( server, "boxlang" );

		// Both sites blocked every cfhttp request from Adobe 2023, Adobe 2025, and Lucee 6 when they
		// were chosen. Sites that block only some requests, such as udemy.com and medium.com, make
		// the test fail at random. expectedText is text from the real page that the challenge page
		// does not have.
		var sites = [
			{ "name" : "Arizona Registrar of Contractors", "url" : "https://roc.az.gov/", "expectedText" : "Arizona Registrar of Contractors" },
			{ "name" : "Zoopla", "url" : "https://www.zoopla.co.uk/", "expectedText" : "Search Property to Buy" }
		];

		describe( "Sites that block cfhttp", function(){
			for ( var site in sites ) {
				// TestBox runs the body later, so pass the site in with data.
				it(
					title = "#site.name#: cfhttp gets the Cloudflare challenge and the module gets the page",
					skip  = !canRun,
					data  = { "site" : site },
					body  = function( data ){
						var site = data.site;

						cfhttp(
							url      = site.url,
							method   = "GET",
							timeout  = 30,
							redirect = true,
							result   = "local.plain"
						);
						// statusCode is "403 Forbidden" on Adobe and Lucee and 403 on BoxLang.
						expect( val( plain.statusCode ) ).toBe( 403, "cfhttp was not blocked by #site.url#. Replace this site." );
						expect( toString( plain.fileContent ) ).toInclude( "Just a moment" );

						var result = getInstance( "CloudScraper@cbcloudscraper" ).get( site.url );

						expect( result.ok ).toBeTrue();
						expect( result.statusCode ).toBe( 200 );
						expect( result.fileContent ).toInclude( site.expectedText );
						expect( result.fileContent ).notToInclude( "Just a moment" );
					}
				);
			}
		} );
	}

}
