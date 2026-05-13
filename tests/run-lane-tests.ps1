param(
    [string]$PlantUmlJar = "..\plantuml.jar"
)

$ErrorActionPreference = "Stop"

$repoRoot = Split-Path -Parent $PSScriptRoot
$jarPath = (Resolve-Path (Join-Path $PSScriptRoot $PlantUmlJar)).Path
$outputDir = Join-Path $PSScriptRoot "output"

if (-not (Test-Path $outputDir)) {
    New-Item -ItemType Directory -Path $outputDir | Out-Null
}

function Assert-ZeroGap([string]$svgPath, [string]$upperLane, [string]$lowerLane) {
    [xml]$svg = Get-Content -Raw -LiteralPath $svgPath
    $ns = New-Object System.Xml.XmlNamespaceManager($svg.NameTable)
    $ns.AddNamespace("svg", "http://www.w3.org/2000/svg")

    $firstLane = $svg.SelectSingleNode("//svg:g[@class='cluster' and @data-qualified-name='$upperLane']/svg:rect", $ns)
    $secondLane = $svg.SelectSingleNode("//svg:g[@class='cluster' and @data-qualified-name='$lowerLane']/svg:rect", $ns)

    if ($null -eq $firstLane -or $null -eq $secondLane) {
        throw "Lane rectangles were not found in $svgPath."
    }

    $culture = [System.Globalization.CultureInfo]::InvariantCulture
    $firstBottom = [double]::Parse($firstLane.GetAttribute("y"), $culture) + [double]::Parse($firstLane.GetAttribute("height"), $culture)
    $secondTop = [double]::Parse($secondLane.GetAttribute("y"), $culture)
    $gap = [math]::Round($secondTop - $firstBottom, 4)

    if ($gap -ne 0) {
        throw "Expected zero visual gap between '$upperLane' and '$lowerLane', but got $gap."
    }
}

function Get-LaneRect([string]$svgPath, [string]$laneName) {
    [xml]$svg = Get-Content -Raw -LiteralPath $svgPath
    $ns = New-Object System.Xml.XmlNamespaceManager($svg.NameTable)
    $ns.AddNamespace("svg", "http://www.w3.org/2000/svg")

    $lane = $svg.SelectSingleNode("//svg:g[@class='cluster' and @data-qualified-name='$laneName']/svg:rect", $ns)
    if ($null -eq $lane) {
        throw "Lane rectangle '$laneName' was not found in $svgPath."
    }

    $culture = [System.Globalization.CultureInfo]::InvariantCulture
    return [pscustomobject]@{
        X = [double]::Parse($lane.GetAttribute("x"), $culture)
        Y = [double]::Parse($lane.GetAttribute("y"), $culture)
        Width = [double]::Parse($lane.GetAttribute("width"), $culture)
        Height = [double]::Parse($lane.GetAttribute("height"), $culture)
    }
}

function Assert-SameWidth([string]$svgPath, [string[]]$laneNames) {
    $widths = @()
    $xs = @()

    foreach ($laneName in $laneNames) {
        $rect = Get-LaneRect $svgPath $laneName
        $widths += $rect.Width
        $xs += $rect.X
    }

    $uniqueWidths = $widths | Select-Object -Unique
    $uniqueXs = $xs | Select-Object -Unique

    if ($uniqueWidths.Count -ne 1 -or $uniqueXs.Count -ne 1) {
        throw "Expected identical lane widths and left borders in $svgPath, but got widths=[$($widths -join ', ')] and x=[$($xs -join ', ')]."
    }
}

function Render-And-Compact([string]$sourcePuml, [string]$outputName) {
    & java -jar $jarPath --format svg --output-dir $outputDir $sourcePuml
    & (Join-Path $repoRoot "scripts\compact-lanes.ps1") -InputSvg (Join-Path $outputDir ([System.IO.Path]::ChangeExtension($outputName, ".svg")))
}

$fixture = (Resolve-Path (Join-Path $PSScriptRoot "fixtures\stacked-lanes.puml")).Path
Render-And-Compact $fixture "stacked-lanes.puml"
Assert-ZeroGap (Join-Path $outputDir "stacked-lanes.svg") "Alpha pool.First lane" "Alpha pool.Second lane"

$example = (Resolve-Path (Join-Path $repoRoot "examples\basic-process.puml")).Path
Render-And-Compact $example "basic-process.puml"
Assert-ZeroGap (Join-Path $outputDir "basic-process.svg") "Sales company.Client" "Sales company.Manager"

$supportExample = (Resolve-Path (Join-Path $repoRoot "examples\technical-support-process.puml")).Path
Render-And-Compact $supportExample "technical-support-process.puml"
$supportSvg = Join-Path $outputDir "technical-support-process.svg"
Assert-ZeroGap $supportSvg "Technical support.1st line support" "Technical support.2nd line support"
Assert-ZeroGap $supportSvg "Technical support.2nd line support" "Technical support.3rd line support"
Assert-SameWidth $supportSvg @(
    "Technical support.1st line support",
    "Technical support.2nd line support",
    "Technical support.3rd line support"
)

Write-Output "Lane compaction tests passed."
