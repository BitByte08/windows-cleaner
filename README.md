# Windows Cleaner

필요 없는 Windows 11 기본 앱을 골라 한 번에 제거하는 GUI 도구입니다.
Windows에 기본 포함된 PowerShell 5.1과 WPF만 사용하므로 따로 설치할 것이 없습니다.

## 실행

`WindowsCleaner.cmd`를 더블 클릭합니다.

터미널에서 실행하려면:

```powershell
powershell -ExecutionPolicy Bypass -File WindowsCleaner.ps1
```

`-DryRun`을 붙이면 "시험 실행"이 켜진 상태로 시작합니다.

## 기능

- PC에 실제로 설치된 앱만 목록에 표시합니다.
- 뉴스, 날씨, Clipchamp, Copilot 같은 Microsoft 기본 앱과 타사 프로모션 앱은 미리 선택되어 있습니다.
- Xbox 관련 앱과 사진, 계산기, 메모장처럼 쓰는 사람도 있는 앱은 직접 선택해야 제거됩니다.
- 시험 실행: 실제로 제거하지 않고 어떤 앱이 제거될지만 기록합니다.
- 관리자로 실행하면 모든 사용자 계정에서 제거하거나, 새 계정에 다시 설치되지 않게 할 수 있습니다.

제거한 앱은 Microsoft Store에서 다시 설치할 수 있습니다. OneDrive와 Edge는 제거 대상이 아닙니다.

## 수정할 때

`WindowsCleaner.ps1`은 UTF-8 BOM으로 저장해야 합니다. BOM이 없으면 Windows PowerShell 5.1에서 한글이 깨집니다.
제거 대상 목록은 스크립트 위쪽의 `$Catalog`에서 고칩니다.
