# Read Apple's public DocC indexes. This checks documentation, not iPhone behavior.
$ErrorActionPreference = 'Stop'
$paths = @(
    'activitykit', 'activitykit/activity', 'activitykit/activitycontent',
    'activitykit/activitystate', 'widgetkit', 'appintents/liveactivityintent',
    'uikit/uiapplication', 'foundation/processinfo', 'foundation/processinfo/activityoptions'
)
foreach ($path in $paths) {
    $doc = Invoke-RestMethod "https://developer.apple.com/tutorials/data/documentation/$path.json"
    $ids = @($doc.topicSections.identifiers | Where-Object { $_ } | Sort-Object -Unique)
    if (!$ids.Count) { "$path no direct members"; continue }
    $members = @($ids | ForEach-Object { $doc.references.$_.title })
    $hits = $members | Where-Object { $_ -match 'wake|idle|sleep|keepalive|timeout|brightness|luminance|backlight|screen|stale' }
    "$path ($($ids.Count)) $($hits -join ', ')"
}
