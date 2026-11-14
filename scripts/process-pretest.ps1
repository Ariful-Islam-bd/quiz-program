# Script: process-pretest.ps1
# Purpose: Auto-replace CSS classes and add mobile CSS to KSC Pre-test files

$folderPath = "D:\complete_quiz_for-Hosting_ver-2-0-0\content\KSC Pre-test Suggestions 2026"

if (-not (Test-Path $folderPath)) {
    Write-Host "❌ Folder not found: $folderPath" -ForegroundColor Red
    exit 1
}

$files = Get-ChildItem -Path $folderPath -Filter "*.html"
$count = 0

$newMobileCSS = @"
@media (max-width: 600px) {
    body { padding: 0; }
    .pt-container { padding: 15px 5px 40px; width: 100%; }
    .pt-card { padding: 18px 10px; margin-bottom: 20px; border-radius: 8px; }
    .pt-title { font-size: 1.05rem; padding: 10px 12px; }
    .pt-sub-title { font-size: 1rem; padding: 8px 12px; }
    .pt-step { font-size: 0.95rem; padding: 6px 10px; }
    .pt-step-explain { font-size: 0.9rem; }
    .katex { font-size: 1em; }
}
"@

foreach ($file in $files) {
    $content = Get-Content $file.FullName -Raw -Encoding UTF8

    # Class Name Replacements
    $content = $content -replace 'class="container"', 'class="pt-container"'
    $content = $content -replace '\.container\s*\{', '.pt-container {'
    
    $content = $content -replace 'class="problem-card"', 'class="pt-card"'
    $content = $content -replace '\.problem-card\s*\{', '.pt-card {'
    
    $content = $content -replace 'class="problem-title"', 'class="pt-title"'
    $content = $content -replace '\.problem-title\s*\{', '.pt-title {'
    
    $content = $content -replace 'class="problem-sub-title"', 'class="pt-sub-title"'
    $content = $content -replace '\.problem-sub-title\s*\{', '.pt-sub-title {'
    
    $content = $content -replace 'class="solution-title"', 'class="pt-solution-title"'
    $content = $content -replace '\.solution-title\s*\{', '.pt-solution-title {'
    
    $content = $content -replace 'class="step"', 'class="pt-step"'
    $content = $content -replace '\.step\s*\{', '.pt-step {'
    
    $content = $content -replace 'class="step-explain"', 'class="pt-step-explain"'
    $content = $content -replace '\.step-explain\s*\{', '.pt-step-explain {'
    
    $content = $content -replace 'class="diagram-box"', 'class="pt-diagram-box"'
    $content = $content -replace '\.diagram-box\s*\{', '.pt-diagram-box {'

    # Replace Mobile CSS block
    if ($content -match '(?s)@media\s*\(max-width:\s*600px\)\s*\{.*?\}\s*</style>') {
        $content = $content -replace '(?s)@media\s*\(max-width:\s*600px\)\s*\{.*?\}(\s*</style>)', "$newMobileCSS`$1"
    } else {
        # If not found, append before </style>
        $content = $content -replace '</style>', "$newMobileCSS`n</style>"
    }

    # Save file
    $content | Out-File -FilePath $file.FullName -Encoding UTF8 -NoNewline
    Write-Host "✅ Processed: $($file.Name)" -ForegroundColor Green
    $count++
}

Write-Host "`n🎉 Total $count files updated successfully!" -ForegroundColor Cyan