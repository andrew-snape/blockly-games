##############################
# Definitions
##############################

SHELL = /bin/bash
REQUIRED_BINS = unzip wget java python3

##############################
# Rules
##############################

all: deps games

index: common
	python3 build/compress.py index

puzzle: common
	python3 build/compress.py puzzle

maze: common
	python3 build/compress.py maze

bird: common
	python3 build/compress.py bird

turtle: common
	python3 build/compress.py turtle

movie: common
	python3 build/compress.py movie

music: common
	python3 build/compress.py music

pond-tutor: common
	python3 build/compress.py pond/tutor

pond-duck: common
	python3 build/compress.py pond/duck

games: index puzzle maze bird turtle movie music pond-tutor pond-duck

common:
	@echo "Converting messages.js to JSON for Translatewiki."
	python3 build/messages_to_json.py
	@echo "Converting JSON from Translatewiki to message files."
	python3 build/json_to_js.py
	@echo

# Pinned versions of third-party dependencies fetched by `deps`, below.
# Bump these deliberately (and re-test `make deps games`) rather than
# floating on `master`/`latest`, which can silently break builds -- e.g.
# an unpinned Closure Compiler upgrade once required a newer JRE than CI had.
CLOSURE_COMPILER_VERSION = 20260804.0.0
ACE_BUILDS_SHA = 184177de1dcc5946b093edba0b0fe1c29c2a127a
BLOCKLY_FOR_BG_SHA = 837051b5466457a8f4e956b95bff334d95c26b85
SOUNDJS_SHA = 5213ac5696142bcba216ef10bef3105e5be1d4ef
JS_INTERPRETER_SHA = 45d00b0c86e48cca1bb3af0f711bc4c0d626c359

deps:
	$(foreach bin,$(REQUIRED_BINS),\
	    $(if $(shell command -v $(bin) 2> /dev/null),$(info Found `$(bin)`),$(error Please install `$(bin)`)))
	mkdir -p build/third-party-downloads
	wget -N https://unpkg.com/google-closure-compiler-java@$(CLOSURE_COMPILER_VERSION)/compiler.jar;
	mv -f compiler.jar build/third-party-downloads/closure-compiler.jar;

	mkdir -p server/html/third-party
	wget -N https://unpkg.com/@babel/standalone@7.14.8/babel.min.js
	mv babel.min.js server/html/third-party/

	wget https://github.com/ajaxorg/ace-builds/archive/$(ACE_BUILDS_SHA).zip -O ace-builds.zip
	unzip -u ace-builds.zip
	rm ace-builds.zip
	rm -rf server/html/third-party/ace/
	mv ace-builds-$(ACE_BUILDS_SHA)/src-noconflict/ server/html/third-party/ace/
	rm -r ace-builds-$(ACE_BUILDS_SHA)/

	wget https://github.com/NeilFraser/blockly-for-BG/archive/$(BLOCKLY_FOR_BG_SHA).zip -O blockly-for-bg.zip
	unzip -u blockly-for-bg.zip
	rm blockly-for-bg.zip
	rm -rf server/html/third-party/blockly/
	mv blockly-for-BG-$(BLOCKLY_FOR_BG_SHA)/ server/html/third-party/blockly/

	wget https://github.com/CreateJS/SoundJS/archive/$(SOUNDJS_SHA).zip -O soundjs.zip
	unzip -u soundjs.zip
	rm soundjs.zip
	rm -rf server/html/third-party/SoundJS/
	mv SoundJS-$(SOUNDJS_SHA)/lib/ server/html/third-party/SoundJS/
	rm -r SoundJS-$(SOUNDJS_SHA)/

	cp third-party/base.js server/html/third-party/
	cp -R third-party/soundfonts server/html/third-party/

	wget https://github.com/NeilFraser/JS-Interpreter/archive/$(JS_INTERPRETER_SHA).zip -O js-interpreter.zip
	unzip -u js-interpreter.zip
	rm js-interpreter.zip
	rm -rf server/html/third-party/JS-Interpreter/
	mv JS-Interpreter-$(JS_INTERPRETER_SHA)/ server/html/third-party/JS-Interpreter/
	@# Compile JS-Interpreter using SIMPLE_OPTIMIZATIONS because the Music game needs to mess with the stack.
	java -jar build/third-party-downloads/closure-compiler.jar\
	  --language_out ECMASCRIPT5\
	  --language_in ECMASCRIPT5\
	  --js server/html/third-party/JS-Interpreter/acorn.js\
	  --js server/html/third-party/JS-Interpreter/interpreter.js\
	  --js_output_file server/html/third-party/JS-Interpreter/compressed.js

stage:
	rm -rf ../html_staging
	rm -rf ../scripts_staging
	rm -rf ../admin_staging
	cp -R server/html ../html_staging
	cp -R server/scripts ../scripts_staging
	cp -R server/admin ../admin_staging
	chmod +x ../scripts_staging/errorReporter.py
	chmod +x ../scripts_staging/gallery_submit.py
	chmod +x ../scripts_staging/gallery_view.py
	chmod +x ../scripts_staging/storage.py
	chmod +x ../admin_staging/expiry.py
	chmod +x ../admin_staging/gallery_delete.py
	chmod +x ../admin_staging/gallery_publish.py
	chmod +x ../admin_staging/gallery_view.py
	# Precompress JavaScript files.
	gzip -9 ../html_staging/common/*.js
	gzip -9 ../html_staging/third-party/ace/*.js
	gzip -9 ../html_staging/third-party/*.js
	gzip -9 ../html_staging/third-party/JS-Interpreter/*.js
	#gzip -9 ../html/generated/*.js -- Currently no such files.
	gzip -9 ../html_staging/*/generated/*.js
	gzip -9 ../html_staging/*/*/generated/*.js
	gzip -9 ../html_staging/generated/msg/*.js
	gzip -9 ../html_staging/*/generated/msg/*.js
	gzip -9 ../html_staging/*/*/generated/msg/*.js
	# Build ready to test at http://staging.blockly.games/

deploy:
	@[ -d ../html_staging ] || ( echo "Error: Directory '../html_staging' not found." >&2; exit 1 )
	@[ -d ../scripts_staging ] || ( echo "Error: Directory '../scripts_staging' not found." >&2; exit 1 )
	@[ -d ../admin_staging ] || ( echo "Error: Directory '../admin_staging' not found." >&2; exit 1 )
	rm -rf ../html
	mv ../html_staging ../html
	rm -rf ../scripts
	mv ../scripts_staging ../scripts
	rm -rf ../admin
	mv ../admin_staging ../admin
	# Build deployed to https://blockly.games

offline: clean-offline
	mkdir offline
	cp -R server/html offline/blockly-games
	rm -f offline/blockly-games/{admin.html,apple-touch-icon.png,favicon.ico,robots.txt}
	rm -rf offline/blockly-games/gallery*
	rm -rf offline/blockly-games/generated/
	rm -rf offline/blockly-games/{./,*,*/*}/src
	rm -f offline/blockly-games/{./,*,*/*}/generated/uncompressed.js
	rm -f offline/blockly-games/index/title.png
	rm -f offline/blockly-games/index/title-beta.png
	rm -f offline/blockly-games/pond/crobots.txt
	rm -rf offline/blockly-games/pond/battle
	rm -f offline/blockly-games/common/stripes.svg
	rm -f offline/blockly-games/third-party/base.js
	rm -f offline/blockly-games/third-party/soundfonts/README.txt

	mv offline/blockly-games/third-party/ace/{ace.js,mode-javascript.js,theme-chrome.js,worker-javascript.js} offline/
	rm -rf offline/blockly-games/third-party/ace/*
	mv offline/{ace.js,mode-javascript.js,theme-chrome.js,worker-javascript.js} offline/blockly-games/third-party/ace/

	mv offline/blockly-games/third-party/SoundJS/soundjs.min.js offline/
	rm -rf offline/blockly-games/third-party/SoundJS/*
	mv offline/soundjs.min.js offline/blockly-games/third-party/SoundJS/

	mv offline/blockly-games/third-party/blockly/media/ offline/
	rm -rf offline/blockly-games/third-party/blockly/*
	mv offline/media/ offline/blockly-games/third-party/blockly/

	mv offline/blockly-games/third-party/JS-Interpreter/compressed.js offline/
	rm -rf offline/blockly-games/third-party/JS-Interpreter/{*,.gitignore}
	mv offline/compressed.js offline/blockly-games/third-party/JS-Interpreter/

	echo '<html><head><meta http-equiv=refresh content="0; url=blockly-games/index.html"/></head></html>' > offline/blockly-games.html
	find offline -name '.DS_Store' -delete

	cd offline; \
	zip -r9 blockly-games.zip blockly-games/ blockly-games.html

clean: clean-games clean-offline clean-deps

clean-games:
	rm -rf server/html/{.,index,puzzle,maze,bird,turtle,movie,music,pond,pond/tutor,pond/duck,gallery}/generated

clean-offline:
	rm -rf offline/

clean-deps:
	rm -rf server/html/third-party
	rm -rf build/third-party-downloads

# Prevent non-traditional rules from exiting with no changes.
.PHONY: deps
