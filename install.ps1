# OptMem installer for Windows (PowerShell). Run it again to update: it only
# replaces the tool and shim, and `memo init` never touches memories that
# already exist.
#
#   irm https://raw.githubusercontent.com/Texarkanine/OptMem-Split/main.split/install.ps1 | iex

& {
    $ErrorActionPreference = "Stop"

    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    } catch {}

    function Find-Python {
        $ErrorActionPreference = "Continue"
        $candidates = @(
            @{ Cmd = "py";      Args = @("-3") },
            @{ Cmd = "python";  Args = @() },
            @{ Cmd = "python3"; Args = @() }
        )
        $probe = "import sys; print(sys.executable) if sys.version_info >= (3, 7) else sys.exit(1)"
        foreach ($c in $candidates) {
            $found = Get-Command $c.Cmd -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
            if (-not $found) { continue }
            try {
                $out = & $found.Source @($c.Args) -c $probe 2>$null
                if ($LASTEXITCODE -eq 0 -and $out) {
                    $exe = ($out | Select-Object -Last 1).ToString().Trim()
                    if ($exe -and (Test-Path -LiteralPath $exe)) {
                        return $exe
                    }
                }
            } catch {}
        }
        return $null
    }

    $pyExe = Find-Python
    if (-not $pyExe) {
        [Console]::Error.WriteLine("OptMem is one Python file, and this machine has no Python 3.7+.")
        [Console]::Error.WriteLine("Install Python 3, then run this line again.")
        throw "Python 3.7+ not found."
    }

    $homeDir = if ($env:USERPROFILE) { $env:USERPROFILE } else { $HOME }
    $dir = Join-Path $homeDir ".optmem"
    $url = if ($env:OPTMEM_URL) { $env:OPTMEM_URL } else { "https://raw.githubusercontent.com/Texarkanine/OptMem-Split/main.split/memo" }
    $memo = Join-Path $dir "memo"
    $memoNew = Join-Path $dir "memo.new"
    $shim = Join-Path $dir "memo.cmd"
    $shimNew = Join-Path $dir "memo.cmd.new"

    New-Item -ItemType Directory -Force -Path $dir | Out-Null

    Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile $memoNew
    Move-Item -Force -LiteralPath $memoNew -Destination $memo

    $escapedExe = $pyExe.Replace("%", "%%")
    $shimLines = @(
        "@echo off",
        "if exist `"$escapedExe`" goto :pinned",
        "where py >nul 2>&1",
        "if not errorlevel 1 goto :py",
        "python `"%~dp0memo`" %*",
        "exit /b %ERRORLEVEL%",
        ":pinned",
        "`"$escapedExe`" `"%~dp0memo`" %*",
        "exit /b %ERRORLEVEL%",
        ":py",
        "py -3 `"%~dp0memo`" %*",
        "exit /b %ERRORLEVEL%"
    )
    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($shimNew, ($shimLines -join "`r`n") + "`r`n", $utf8NoBom)
    Move-Item -Force -LiteralPath $shimNew -Destination $shim

    & $pyExe $memo init
    if ($LASTEXITCODE -ne 0) {
        throw "memo init failed with exit code $LASTEXITCODE"
    }
}
