param(
    [Parameter(Mandatory = $true)]
    [string]$InputSvg,

    [string]$OutputSvg = ""
)

$resolvedInput = (Resolve-Path $InputSvg).Path
if ($OutputSvg -eq "") {
    $resolvedOutput = $resolvedInput
} else {
    $resolvedOutput = $OutputSvg
}

[xml]$svg = Get-Content -Raw -LiteralPath $resolvedInput
$ns = New-Object System.Xml.XmlNamespaceManager($svg.NameTable)
$ns.AddNamespace("svg", "http://www.w3.org/2000/svg")

function Get-Float([System.Xml.XmlElement]$element, [string]$name) {
    return [double]::Parse($element.GetAttribute($name), [System.Globalization.CultureInfo]::InvariantCulture)
}

function Set-Float([System.Xml.XmlElement]$element, [string]$name, [double]$value) {
    $element.SetAttribute($name, $value.ToString("0.####", [System.Globalization.CultureInfo]::InvariantCulture))
}

function Shift-PathX([System.Xml.XmlElement]$pathElement, [double]$deltaX) {
    $culture = [System.Globalization.CultureInfo]::InvariantCulture
    $updated = [System.Text.RegularExpressions.Regex]::Replace(
        $pathElement.GetAttribute("d"),
        "(-?\d+(?:\.\d+)?),(-?\d+(?:\.\d+)?)",
        {
            param($match)
            $x = [double]::Parse($match.Groups[1].Value, $culture) + $deltaX
            $y = $match.Groups[2].Value
            return $x.ToString("0.####", $culture) + "," + $y
        }
    )
    $pathElement.SetAttribute("d", $updated)
}

function Get-ClusterRecord([System.Xml.XmlElement]$cluster) {
    $qualifiedName = $cluster.GetAttribute("data-qualified-name")
    $rect = $cluster.SelectSingleNode("./svg:rect", $ns)

    if ($rect -ne $null) {
        return [pscustomobject]@{
            Group = $cluster
            QualifiedName = $qualifiedName
            HasNotch = ($null -ne $cluster.SelectSingleNode("./svg:path", $ns))
            X = Get-Float $rect "x"
            Y = Get-Float $rect "y"
            Width = Get-Float $rect "width"
            Height = Get-Float $rect "height"
            Rect = $rect
            Path = $cluster.SelectSingleNode("./svg:path", $ns)
            Text = $cluster.SelectSingleNode("./svg:text", $ns)
        }
    }

    return $null
}

$clusterNodes = $svg.SelectNodes("//svg:g[@class='cluster']", $ns)
$clusters = @()
foreach ($clusterNode in $clusterNodes) {
    $record = Get-ClusterRecord $clusterNode
    if ($null -ne $record) {
        $clusters += $record
    }
}

$pools = $clusters | Where-Object { -not $_.QualifiedName.Contains(".") }
foreach ($pool in $pools) {
    $prefix = $pool.QualifiedName + "."
    $lanes = $clusters |
        Where-Object {
            $_.QualifiedName.StartsWith($prefix) -and
            -not $_.QualifiedName.Substring($prefix.Length).Contains(".") -and
            $_.HasNotch
        } |
        Sort-Object Y

    if ($lanes.Count -gt 0) {
        $targetX = ($lanes | Measure-Object X -Minimum).Minimum
        $targetRight = ($lanes | ForEach-Object { $_.X + $_.Width } | Measure-Object -Maximum).Maximum
        $targetWidth = $targetRight - $targetX

        foreach ($lane in $lanes) {
            $deltaX = $targetX - $lane.X
            Set-Float $lane.Rect "x" $targetX
            Set-Float $lane.Rect "width" $targetWidth

            if ($null -ne $lane.Path) {
                Shift-PathX $lane.Path $deltaX
            }

            if ($null -ne $lane.Text) {
                Set-Float $lane.Text "x" ((Get-Float $lane.Text "x") + $deltaX)
            }

            $lane.X = $targetX
            $lane.Width = $targetWidth
        }
    }

    for ($i = 0; $i -lt ($lanes.Count - 1); $i++) {
        $currentLane = $lanes[$i]
        $nextLane = $lanes[$i + 1]
        $laneBottom = $currentLane.Y + $currentLane.Height
        $gap = $nextLane.Y - $laneBottom

        if ($gap -gt 0.01) {
            Set-Float $currentLane.Rect "height" ($currentLane.Height + $gap)
            $currentLane.Height += $gap
        }
    }
}

$settings = New-Object System.Xml.XmlWriterSettings
$settings.Indent = $false
$settings.Encoding = [System.Text.UTF8Encoding]::new($false)
$writer = [System.Xml.XmlWriter]::Create($resolvedOutput, $settings)
$svg.Save($writer)
$writer.Dispose()
