include("textext.jl")

preamble    = raw"C:/Users/Manuel/Sciebo/work/presentations/preamble.tex"
engine      = "pdflatex"
scale       = 0.7
svg_file    = raw"C:/Users/Manuel/Sciebo/work/presentations/tumor_modelling/random.svg"

snippets = [
    raw"$\cdiv{\bg{\sigma}} = \bg{0}$",
    raw"$\F = \Fels \ctmuls \Fanels$",
    raw"$\C = \ctrans{\F} \ctmuls \F$",
    raw"\begin{equation} \frac{1}{2}\cintS{\bod_0}\bl{S}:\delta \C \dV - \cintS{\surf_0} \tilde{\bl{t}} \ctmuls \delta \bl{u} \dA = 0 \end{equation}"
]

g_strings = ""

for (ii,snippet) in enumerate(snippets)
    str=latex_to_svg_string(snippet, preamble;
                        engine, scale)

    m = match(r"<g[\s\S]*<\/g>", str)
    g_block = m === nothing ? error("No <g> found") : m.match
    
    m = match(r"\btransform\s*=\s*(['\"])matrix\(\s*(?!-)[0-9.]+\s+[0-9.\-]+\s+[0-9.\-]+\s+(?!-)[0-9.]+\s+[0-9.\-]+\s+[0-9.\-]+\s*\)\1", g_block)             # first match
    transform = m === nothing ? "no match" : m.match

    # TODOmk spacing here!

    margin_y = ii*30

    g_block = replace(g_block, transform  => transform[1:end-1]*" translate(0.0, $margin_y)'")

    g_strings *= g_block
end


svg_str = """
<svg
   xmlns="http://www.w3.org/2000/svg"
   xmlns:inkscape="http://www.inkscape.org/namespaces/inkscape"
   xmlns:sodipodi="http://sodipodi.sourceforge.net/DTD/sodipodi-0.dtd"
   version="1.1"
   width="100mm"
   height="100mm"
   viewBox="0 0 100 100">
   $g_strings
</svg>
"""

open(svg_file, "w") do io
    write(io, svg_str)
end

<