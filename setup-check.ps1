param(
  [switch]$VerboseOutput
)

$ErrorActionPreference = 'Stop'

function Write-Status {
  param(
    [string]$Label,
    [string]$Value,
    [string]$State
  )

  $prefix = switch ($State) {
    'OK' { '[OK]    ' }
    'WARN' { '[WARN]  ' }
    'FAIL' { '[FAIL]  ' }
    default { '[INFO]  ' }
  }

  Write-Host ("{0}{1}: {2}" -f $prefix, $Label, $Value)
}

function Test-Command {
  param([string]$Name)
  return [bool](Get-Command $Name -ErrorAction SilentlyContinue)
}

Write-Host '=== Snake Android Setup Check ==='
Write-Host ("Project: {0}" -f (Get-Location).Path)
Write-Host ''

$issues = @()

# 1) Wrapper files
$wrapperFiles = @(
  'gradlew.bat',
  'gradlew',
  'gradle\\wrapper\\gradle-wrapper.jar',
  'gradle\\wrapper\\gradle-wrapper.properties'
)

$missingWrapper = @()
foreach ($file in $wrapperFiles) {
  if (-not (Test-Path $file)) {
    $missingWrapper += $file
  }
}

if ($missingWrapper.Count -eq 0) {
  Write-Status 'Gradle wrapper files' 'Present' 'OK'
} else {
  Write-Status 'Gradle wrapper files' ("Missing: {0}" -f ($missingWrapper -join ', ')) 'FAIL'
  $issues += 'Gradle wrapper files are missing.'
}

# 2) Java check
$javaCmdExists = Test-Command 'java'
$javaHome = $env:JAVA_HOME

if ($javaCmdExists) {
  try {
    $javaVersion = (& java -version 2>&1 | Select-Object -First 1)
    Write-Status 'Java command' $javaVersion 'OK'
  } catch {
    Write-Status 'Java command' 'Found but failed to execute.' 'FAIL'
    $issues += 'Java command exists but failed to run.'
  }
} else {
  Write-Status 'Java command' 'Not found in PATH' 'FAIL'
  $issues += 'Install JDK 17+ and add java to PATH.'
}

if ([string]::IsNullOrWhiteSpace($javaHome)) {
  Write-Status 'JAVA_HOME' 'Not set' 'WARN'
  $issues += 'Set JAVA_HOME to your JDK folder.'
} else {
  if (Test-Path $javaHome) {
    Write-Status 'JAVA_HOME' $javaHome 'OK'
  } else {
    Write-Status 'JAVA_HOME' ("Path not found: {0}" -f $javaHome) 'FAIL'
    $issues += 'JAVA_HOME points to a non-existing path.'
  }
}

# 3) Android SDK check
$sdkPath = $env:ANDROID_SDK_ROOT
if ([string]::IsNullOrWhiteSpace($sdkPath)) {
  $sdkPath = $env:ANDROID_HOME
}

if ([string]::IsNullOrWhiteSpace($sdkPath)) {
  Write-Status 'Android SDK env' 'ANDROID_SDK_ROOT/ANDROID_HOME not set' 'FAIL'
  $issues += 'Set ANDROID_SDK_ROOT (or ANDROID_HOME) to your Android SDK path.'
} else {
  if (Test-Path $sdkPath) {
    Write-Status 'Android SDK path' $sdkPath 'OK'

    $requiredSdkSubdirs = @('platform-tools', 'platforms', 'build-tools')
    foreach ($sub in $requiredSdkSubdirs) {
      $full = Join-Path $sdkPath $sub
      if (Test-Path $full) {
        Write-Status ("SDK/{0}" -f $sub) 'Present' 'OK'
      } else {
        Write-Status ("SDK/{0}" -f $sub) 'Missing' 'WARN'
        $issues += ("Android SDK component folder missing: {0}" -f $sub)
      }
    }
  } else {
    Write-Status 'Android SDK path' ("Not found: {0}" -f $sdkPath) 'FAIL'
    $issues += 'Android SDK environment variable points to a non-existing path.'
  }
}

# 4) Gradle wrapper dry run
if (Test-Path '.\\gradlew.bat') {
  try {
    $gradleOutput = & .\\gradlew.bat -v 2>&1
    if ($LASTEXITCODE -eq 0) {
      $gradleLine = ($gradleOutput | Select-String -Pattern '^Gradle\s+[0-9]' | Select-Object -First 1).Line
      if ([string]::IsNullOrWhiteSpace($gradleLine)) {
        $gradleLine = 'Gradle wrapper executed successfully.'
      }
      Write-Status 'Gradle wrapper run' $gradleLine 'OK'
    } else {
      $summary = ($gradleOutput | Select-Object -First 1)
      Write-Status 'Gradle wrapper run' ("Failed: {0}" -f $summary) 'FAIL'
      $issues += 'Gradle wrapper could not execute successfully.'
      if ($VerboseOutput) {
        Write-Host ''
        Write-Host '--- gradlew output ---'
        $gradleOutput | ForEach-Object { Write-Host $_ }
        Write-Host '----------------------'
      }
    }
  } catch {
    Write-Status 'Gradle wrapper run' $_.Exception.Message 'FAIL'
    $issues += 'Gradle wrapper run threw an exception.'
  }
}

Write-Host ''
if ($issues.Count -eq 0) {
  Write-Host 'Result: Environment looks ready to build.'
  exit 0
} else {
  Write-Host 'Result: Setup is incomplete.'
  Write-Host 'Actions needed:'
  $issues | Select-Object -Unique | ForEach-Object { Write-Host ("- {0}" -f $_) }
  exit 1
}
