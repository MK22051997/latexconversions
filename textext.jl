using EzXML

function latex_to_svg_string(snippet::AbstractString, preamble::AbstractString;
                             engine::AbstractString = "pdflatex",
                             scale::Real = 0.7)

    mktempdir() do td
        tex = joinpath(td, "snippet.tex")
        open(tex, "w") do io
            println(io, raw"\documentclass[preview]{standalone}")
            println(io, raw"\input{" * preamble * "}")
            println(io, raw"\begin{document}")
            println(io, snippet)
            println(io, raw"\end{document}")
        end

        pdfpath = joinpath(td, "snippet.pdf")
        dvipath = joinpath(td, "snippet.dvi")

        cd(td) do
            if engine == "latex"
                # classic latex -> DVI
                run(`latex -interaction=nonstopmode -halt-on-error snippet.tex`)
                isfile(dvipath) || error("LaTeX failed (no snippet.dvi). Check snippet.log")
                run(`dvisvgm --no-fonts --exact --page=1 --scale=$(scale) snippet.dvi -o snippet.svg`)
            else
                # (pdf|lua|xe)latex -> PDF
                run(`$engine -interaction=nonstopmode -halt-on-error snippet.tex`)
                isfile(pdfpath) || error("LaTeX failed (no snippet.pdf). Check snippet.log")
                # IMPORTANT: tell dvisvgm that input is PDF
                run(`dvisvgm --pdf --no-fonts --exact --page=1 --scale=$(scale) snippet.pdf -o snippet.svg`)
            end
        end

        return read(joinpath(td, "snippet.svg"), String)
    end
end


function find_text_xy_tex_block(svg::AbstractString)
    # (?s): dot matches newlines; (?:\w+:)? handles optional XML namespaces (like svg:text)
    text_re = r"(?is)<(?:\w+:)?text\b([^>]*)>(.*?)</(?:\w+:)?text>"
    out = Vector{NamedTuple{(:x, :y, :tex, :block),Tuple{Float64,Float64,String,String}}}()

    for m in eachmatch(text_re, svg)
        attrs = m.captures[1]
        inner = m.captures[2]
        full_block = m.match  # full <text>...</text> block

        # extract x and y (handles single or multiple)
        mx = match(r"\bx\s*=\s*(['\"])(.*?)\1", attrs)
        my = match(r"\by\s*=\s*(['\"])(.*?)\1", attrs)
        xstr = mx === nothing ? "0" : mx.captures[2]
        ystr = my === nothing ? "0" : my.captures[2]
        x = try parse(Float64, split(xstr, r"[ ,]+"; limit=2)[1]) catch; 0.0 end
        y = try parse(Float64, split(ystr, r"[ ,]+"; limit=2)[1]) catch; 0.0 end

        # remove tspan and other tags, leaving only TeX content
        tex = replace(inner, r"(?s)<[^>]+>" => "") |> strip

        push!(out, (x=x, y=y, tex=tex, block=full_block))
    end

    return out
end


preamble    = raw"C:/Users/Manuel/Sciebo/work/presentations/preamble.tex"
engine      = "pdflatex"
scale       = 0.3

svg = read("C:/Users/Manuel/Sciebo/work/presentations/tumor_modelling/volumetric_growth.svg", String)
texts_latex = find_text_xy_tex_block(svg)

for (x,y,snippet,text_block) in text_with_coordinates
    str = latex_to_svg_string(snippet, preamble; engine=engine, scale=scale)

    # open("C:/Users/Manuel/Sciebo/work/presentations/tumor_modelling/str.svg", "w") do io
    #     write(io, str)
    # end

    m = match(r"<g[\s\S]*<\/g>", str)
    g_block = m === nothing ? error("No <g> found") : m.match

    re = r"(?i)\btransform\s*=\s*(['\"])matrix\([^)]*\)\1"

    m = match(re, g_block)            # first occurrence
    full_attr = m === nothing ? nothing : m.match
    full_attr_cut = replace(full_attr, "transform='"=>"")


    g_block = replace(g_block, full_attr => "transform='translate($x, $y) "*full_attr_cut)

    # open("C:/Users/Manuel/Sciebo/work/presentations/tumor_modelling/g_block.svg", "w") do io
    #     write(io, g_block)
    # end
    svg = replace(svg, text_block => g_block)
end

open("C:/Users/Manuel/Sciebo/work/presentations/tumor_modelling/volumetric_growth_conv.svg", "w") do io
    write(io, svg)
end





