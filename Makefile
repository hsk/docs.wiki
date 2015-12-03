all:
	php mk.php > _Sidebar.md
	git add *.md
	git commit -a
	git push
