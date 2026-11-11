# silicium needs LuaLaTeX. Build with LuaLaTeX by default (pdf_mode 4), and also when an
# editor calls `latexmk -pdf` (VS Code's LaTeX Workshop does), which asks for pdflatex.
$pdf_mode = 4;
$pdflatex = 'lualatex %O %S';
