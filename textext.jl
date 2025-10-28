#= save as texify_svg.jl
   Usage: julia texify_svg.jl input.svg output.svg preamble.tex
=#

using EzXML, SHA, Printf

latex_template(preamble::String, body::String) = """
\\documentclass[varwidth]{standalone}
\\usepackage{amsmath,amssymb}
$preamble
\\begin{document}
$body
\\end{document}
"""

latex_math_re = r"\$(\S(?:.*?\S)?)\$|\\\((.+?)\\\)|\\\[(.+?)\\\]"

function render_snippet(snippet::String; preamble::String="", engine::String="latex", cache::String=".texsvg-cache")
    isdir(cache) || mkdir(cache)
    key = bytes2hex(sha256("$engine\0$preamble\0$snippet"))[1:16]
    outsvg = joinpath(cache, "snippet-$key.svg")
    if !isfile(outsvg)
        mktempdir() do td
            texfile = joinpath(td, "s.tex")
            open(texfile, "w") do io
                write(io, latex_template(preamble, snippet))
            end
            if engine == "latex"
                run(pipeline(`latex -interaction=batchmode s.tex`, cwd=td, stdout=devnull, stderr=devnull))
                dvi = joinpath(td, "s.dvi")
                run(pipeline(`dvisvgm --no-fonts --exact -n -o $(outsvg) $(dvi)`, stdout=devnull, stderr=devnull))
            else
                run(pipeline(`pdflatex -interaction=batchmode s.tex`, cwd=td, stdout=devnull, stderr=devnull))
                pdf = joinpath(td, "s.pdf")
                run(pipeline(`dvisvgm --no-fonts --exact -n -o $(outsvg) $(pdf)`, stdout=devnull, stderr=devnull))
            end
        end
    end
    return outsvg
end

function first_math(text::String)
    m = match(latex_math_re, text)
    m === nothing && return nothing
    return something(m.captures[1], m.captures[2], m.captures[3])
end

function texify_svg(infile::String, outfile::String; preamblefile::Union{Nothing,String}=nothing, engine="latex", baseline=0.75)
    preamble = preamblefile === nothing ? "" : "\n" * read(preamblefile, String) * "\n"
    doc = EzXML.read_xml(infile)
    ns = "http://www.w3.org/2000/svg"
    Svg = EzXML.Namespace(ns)
    changed = false

    for node in eachmatch("//svg:text", doc, ("svg", ns))
        content = join(text(x) for x in eachnode(node) if nodetype(x) == EzXML.Text)
        math = first_math(strip(content))
        math === nothing && continue

        # position / font size (defaults)
        x = tryparse(Float64, get(node, "x", "0")); x === nothing && (x = 0.0)
        y = tryparse(Float64, get(node, "y", "0")); y === nothing && (y = 0.0)
        fs = get(node, "font-size", "12")
        fs_val = tryparse(Float64, replace(fs, "px" => "")); fs_val === nothing && (fs_val = 12.0)

        # compile LaTeX to SVG
        svgfile = render_snippet("\$$(math)\$"; preamble=preamble, engine=engine)

        # parse snippet svg and collect children (paths/groups)
        snip = EzXML.read_xml(svgfile)
        root = root(snip)
        g = Element(Svg, "g")
        for child in children(root)
            # skip <defs> to avoid id collisions; --no-fonts should inline paths anyway
            name(child) == "defs" && continue
            push!(g, deepcopy(child))
        end

        # simple scale: 10pt -> 1em; map 10pt to fs_val px
        scale = fs_val / 10.0
        dy = baseline * fs_val

        wrap = Element(Svg, "g")
        set_attribute!(wrap, "transform", @sprintf("translate(%g,%g) scale(%g) translate(0,%g)", x, y, scale, -dy/scale))
        for child in children(g); push!(wrap, child); end

        # replace text node
        parent = node.parent
        replace!(parent, node, wrap)
        changed = true
    end

    changed || @warn "No LaTeX-like text ($...$, \\(...\\), \\[...\\]) found."
    open(outfile, "w") do io
        print(io, string(doc))
    end
end

# CLI
if abspath(PROGRAM_FILE) == @__FILE__
    if length(ARGS) < 2
        println("Usage: julia texify_svg.jl input.svg output.svg [preamble.tex]")
        exit(1)
    end
    infile, outfile = ARGS[1], ARGS[2]
    preamble = length(ARGS) >= 3 ? ARGS[3] : nothing
    texify_svg(infile, outfile; preamblefile=preamble)
end
