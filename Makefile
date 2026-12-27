MOD_NAME = rosetta
SOURCES = rosetta scripts ui
URL = https://www.nexusmods.com/battlebrothers/mods/802
DISCORD = 1298592894235705344

include .env
export
SHELL := /bin/bash

.ONESHELL:
test: check-compile
	@set -e;
	TMP_FILE=$$(mktemp);
	squirrel test.nut 2> >(tee "$$TMP_FILE" >&2);
	if [ -s "$$TMP_FILE" ]; then
		rm "$$TMP_FILE"
		exit 1
	fi

zip: test
	@set -e;
	LAST_TAG=$$(git tag -l --sort=-creatordate | grep . | head -n1);
	echo $$LAST_TAG;
	MODIFIED=$$( git diff $$LAST_TAG --quiet $(SOURCES) || echo _MODIFIED);
	FILENAME=mod_$(MOD_NAME)_$${LAST_TAG}$${MODIFIED}.zip;
	zip --filesync -r "$${FILENAME}" $(SOURCES);

clean:
	@rm -f *_MODIFIED.zip;

install:
	@python3 ../bb.py install

check-compile:
	@set -e
	find . -name \*.nut -print0 | xargs -0 -n1 squirrel -c && echo "Syntax OK"
	rm out.cnut

# Regression sweep for extractor changes: every mod whose own check runs rosetta, plus xbe.
recheck:
	@python3 ../bb.py recheck
