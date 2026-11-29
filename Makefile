# Host tests of the pure-C modules and of the portal. They need only gcc, make
# and python3: no board, SDK or cloud account.
MODULES := src/alert src/app src/bench src/demo src/fence src/fence_codec \
           src/fence_manager src/geofence src/telemetry
SANITIZED := src/geofence src/fence_codec src/fence_manager

.PHONY: test stress sanitize portal-test clean help

test:            ## unit tests of every pure-C module
	@for m in $(MODULES); do echo "== $$m"; $(MAKE) --no-print-directory -C $$m test || exit 1; done

stress:          ## randomized test of the geofence engine (about 3.8 million cases)
	$(MAKE) --no-print-directory -C src/geofence stress

sanitize:        ## engine, codec and fence manager under AddressSanitizer and UBSan
	@for m in $(SANITIZED); do echo "== $$m"; $(MAKE) --no-print-directory -C $$m sanitize || exit 1; done

portal-test:     ## Python tests of the fence portal and its codec
	cd tools/fence_portal && python3 -m unittest test_fence_codec test_server

clean:           ## remove every host build artifact
	@for m in $(MODULES); do $(MAKE) --no-print-directory -C $$m clean; done

help:
	@grep -E '^[a-z-]+:.*##' $(MAKEFILE_LIST) | sed 's/:.*## /\t/'
