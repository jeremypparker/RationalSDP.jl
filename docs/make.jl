using Documenter
using RationalSDP

# Keep the copyable JuMP example and the option tables in sync with the solver.
readme = read(joinpath(@__DIR__, "..", "README.md"), String)
quickstart = only(match(r"```julia\r?\n(.*?)```"s, readme).captures)
result = include_string(Module(:QuickStart), quickstart, "README.md")
@assert result isa Rational{BigInt} && 99//100 < result <= 1

defaults = Settings()
documented = Symbol[]
row = r"^\| `(\w+)` \| `(\w+)` \| `([^`]+)` \|"
for file in ("settings.md", "limits.md")
    for line in eachline(joinpath(@__DIR__, "src", file))
        entry = match(row, line)
        isnothing(entry) && continue
        name, type, value = entry.captures
        field = Symbol(name)
        push!(documented, field)
        @assert fieldtype(Settings, field) === getfield(Base, Symbol(type)) name
        default = getfield(defaults, field)
        matches = if default isa BigFloat
            parse(BigFloat, value) == default
        elseif default isa Int
            parse(Int, replace(value, "_" => "")) == default
        elseif default isa DataType
            RationalSDP._convert_setting_value(DataType, strip(value, '"')) === default
        else
            value == repr(default)
        end
        @assert matches "Check default for $name"
    end
end
@assert allunique(documented) && Set(documented) == Set(fieldnames(Settings))

makedocs(;
    sitename = "RationalSDP.jl",
    modules = [RationalSDP],
    checkdocs = :exports,
    # OneDrive can mark generated folders read-only on Windows.
    clean = !Sys.iswindows() || get(ENV, "CI", "false") == "true",
    format = Documenter.HTML(;
        prettyurls = get(ENV, "CI", "false") == "true",
        assets = ["assets/settings.css"],
    ),
    pages = [
        "Introduction" => "index.md",
        "Modelling" => ["models.md", "sos.md", "parameters.md"],
        "Reference" => ["settings.md", "limits.md", "api.md"],
        "Methods" => ["algorithm.md", "faces.md"],
        "development.md",
    ],
)
