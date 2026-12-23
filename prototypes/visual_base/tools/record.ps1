# Grava um roteiro do prototipo em mp4 (1080x1920, 60 fps).
# Uso: record.ps1 -Name turno -Out pasta -Options demo=turno,launch=0
param([string]$Name, [string]$Out, [string[]]$Options, [int]$Fps = 60)
$godot = "E:\Exodus\Godot_v4.7.2-stable_win64_console.exe"
$proj = Split-Path $PSScriptRoot
New-Item -ItemType Directory -Force $Out | Out-Null
$log = Join-Path $Out "$Name.log"
$avi = Join-Path $Out "$Name.avi"

# A janela fica pequena, fora da tela e sem foco; a imagem sai em 1080x1920 pelo modo "viewport".
$override = Join-Path $proj "override.cfg"
Set-Content -Path $override -Encoding ascii -Value "[display]", "window/size/window_width_override=360", "window/size/window_height_override=640", "window/stretch/mode=`"viewport`"", "window/stretch/aspect=`"keep`"", "window/size/initial_position_type=0", "window/size/initial_position=Vector2i(6000, 200)", "window/size/no_focus=true", "[editor]", "movie_writer/video_quality=0.97"
try {
    & $godot --path $proj --fixed-fps $Fps --write-movie $avi -- $Options > $log
} finally {
    Remove-Item $override
}
ffmpeg -y -v error -i $avi -vf "scale=in_color_matrix=bt601:in_range=pc:out_color_matrix=bt709:out_range=tv,format=yuv420p" -colorspace bt709 -color_primaries bt709 -color_trc bt709 -c:v libx264 -crf 18 -preset medium -c:a aac -b:a 160k -movflags +faststart (Join-Path $Out "$Name.mp4")
Remove-Item $avi
"{0}: {1} s" -f $Name, (ffprobe -v error -show_entries format=duration -of csv=p=0 (Join-Path $Out "$Name.mp4"))
Select-String -Path $log -Pattern "ERROR|at: |Parse|leaked" | Select-Object -First 12 | ForEach-Object { $_.Line }
