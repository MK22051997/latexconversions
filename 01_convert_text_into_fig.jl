include("textext.jl")

preamble    = raw"C:/Users/Manuel/Sciebo/work/presentations/preamble.tex"
engine      = "pdflatex"
scale       = 0.3
svg_file    = raw"C:/Users/Manuel/Sciebo/work/presentations/tumor_modelling/volumetric_growth.svg"

svg = convert_text_to_latex_svg(svg_file, preamble; engine, scale)

open(svg_file, "w") do io
    write(io, svg)
end