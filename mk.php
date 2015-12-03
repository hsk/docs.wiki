<?php
$files = glob("*.md");
$files = array_filter($files, function($f){return $f!="Home.md" && $f[0]!="_";});
array_unshift($files, "Home.md");
?>
<?php foreach($files as $file) { ?>
- [[<?php echo str_replace(" ", "-", preg_replace("/.md\$/", "", $file)) ?>]]
<?php } ?>
