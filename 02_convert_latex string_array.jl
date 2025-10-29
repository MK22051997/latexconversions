include("textext.jl")

preamble    = raw"C:/Users/Manuel/Sciebo/work/presentations/preamble.tex"
engine      = "pdflatex"
scale       = 0.7
svg_file    = raw"C:/Users/Manuel/Sciebo/work/presentations/tumor_modelling/random.svg"

snippets = [
    raw"$\cdiv{\bg{\sigma}} = \bg{0}$",
    raw"$\F = \Fels \ctmuls \Fanels$",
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

    margin_y = ii*20

    g_block = replace(g_block, transform  => transform[1:end-1]*" translate(0.0, $margin_y)'")

    g_strings *= g_block
    println(g_block)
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
# svg_str = """
# <svg
#    width="210mm"
#    height="297mm"
#    viewBox="0 0 210 297"
#    version="1.1"
#    id="svg1"
#    inkscape:version="1.4.2 (f4327f4, 2025-05-13)"
#    sodipodi:docname="growth_modelling.svg"
#    inkscape:export-filename="normal_defo.svg"
#    inkscape:export-xdpi="96"
#    inkscape:export-ydpi="96"
#    xmlns:inkscape="http://www.inkscape.org/namespaces/inkscape"
#    xmlns:sodipodi="http://sodipodi.sourceforge.net/DTD/sodipodi-0.dtd"
#    xmlns="http://www.w3.org/2000/svg"
#    xmlns:svg="http://www.w3.org/2000/svg"
#    xmlns:ns6="http://www.iki.fi/pav/software/textext/">
#   <sodipodi:namedview
#      id="namedview1"
#      pagecolor="#ffffff"
#      bordercolor="#000000"
#      borderopacity="0.25"
#      inkscape:showpageshadow="2"
#      inkscape:pageopacity="0.0"
#      inkscape:pagecheckerboard="0"
#      inkscape:deskcolor="#d1d1d1"
#      inkscape:document-units="mm"
#      inkscape:zoom="1.0167041"
#      inkscape:cx="-526.21013"
#      inkscape:cy="146.0602"
#      inkscape:window-width="1920"
#      inkscape:window-height="1009"
#      inkscape:window-x="1912"
#      inkscape:window-y="-8"
#      inkscape:window-maximized="1"
#      inkscape:current-layer="layer1"
#      inkscape:pageshadow="0"
#      showgrid="false"
#      showguides="false">
#     <inkscape:page
#        x="9.423869e-14"
#        y="0"
#        width="26.96314"
#        height="25.122992"
#        id="page1"
#        margin="0"
#        bleed="0" />
#   </sodipodi:namedview>
#   <defs
#      id="defs1" /> \n
#     $g_strings \n
# </svg>
# """

open(svg_file, "w") do io
    write(io, svg_str)
end
