TL_FILE := src/main.tl

run:
	tl gen ${TL_FILE}
	love src/