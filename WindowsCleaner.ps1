<#
    Windows Cleaner - Windows 11 기본 앱 제거 도구
    실행: WindowsCleaner.cmd 더블 클릭 (또는 powershell -ExecutionPolicy Bypass -File WindowsCleaner.ps1)
    -DryRun : 실제로 제거하지 않고 어떤 작업을 할지만 기록합니다.
#>
param([switch]$DryRun)

Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase

$IsAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)

Add-Type -TypeDefinition @'
using System.ComponentModel;
public class OmwAppItem : INotifyPropertyChanged {
    public event PropertyChangedEventHandler PropertyChanged;
    private bool _isChecked;
    public string Name { get; set; }
    public string DisplayName { get; set; }
    public string Description { get; set; }
    public string Category { get; set; }
    public bool Recommended { get; set; }
    public bool IsChecked {
        get { return _isChecked; }
        set {
            if (_isChecked == value) return;
            _isChecked = value;
            if (PropertyChanged != null) PropertyChanged(this, new PropertyChangedEventArgs("IsChecked"));
        }
    }
}
'@

# ---------------------------------------------------------------------------
# 제거 대상 목록.  P = 패키지 이름 패턴, R = 기본 선택(권장) 여부
# 구체적인 이름을 와일드카드 패턴보다 앞에 둡니다.
# ---------------------------------------------------------------------------
$Categories = [ordered]@{
    ms     = 'Microsoft 기본 앱'
    third  = '타사 프로모션 앱'
    xbox   = '게임 및 Xbox'
    useful = '쓰는 사람도 있는 앱'
}

$Catalog = @(
    # --- Microsoft 기본 앱 ---
    @{P='Microsoft.BingNews';                    N='뉴스';                    D='Microsoft 뉴스 피드';                 C='ms'; R=$true}
    @{P='Microsoft.BingWeather';                 N='날씨';                    D='MSN 날씨';                            C='ms'; R=$true}
    @{P='Microsoft.BingSearch';                  N='Bing 검색';               D='시작 메뉴 웹 검색 연동';              C='ms'; R=$true}
    @{P='Microsoft.Bing*';                       N='Bing 앱';                 D='MSN/Bing 계열 앱';                    C='ms'; R=$true}
    @{P='Microsoft.News';                        N='뉴스';                    D='Microsoft 뉴스';                      C='ms'; R=$true}
    @{P='Microsoft.Copilot';                     N='Copilot';                 D='Microsoft Copilot AI 도우미';         C='ms'; R=$true}
    @{P='Microsoft.Windows.Ai.Copilot.Provider'; N='Copilot 공급자';          D='Copilot 연동 구성 요소';              C='ms'; R=$true}
    @{P='Microsoft.549981C3F5F10';               N='Cortana';                 D='지원이 종료된 음성 비서';             C='ms'; R=$true}
    @{P='Microsoft.GetHelp';                     N='도움말 보기';             D='Microsoft 지원 앱';                   C='ms'; R=$true}
    @{P='Microsoft.Getstarted';                  N='팁';                      D='Windows 사용 팁';                     C='ms'; R=$true}
    @{P='Microsoft.WindowsFeedbackHub';          N='피드백 허브';             D='Microsoft에 의견 보내기';             C='ms'; R=$true}
    @{P='Microsoft.MicrosoftOfficeHub';          N='Microsoft 365 (Office)';  D='Office 홍보/허브 앱 (Office 본체 아님)'; C='ms'; R=$true}
    @{P='Microsoft.M365Companions';              N='Microsoft 365 도우미';    D='작업 표시줄 M365 도우미 앱';          C='ms'; R=$true}
    @{P='Microsoft.MicrosoftSolitaireCollection'; N='솔리테어 컬렉션';        D='카드 게임';                           C='ms'; R=$true}
    @{P='Microsoft.People';                      N='피플';                    D='연락처 앱';                           C='ms'; R=$true}
    @{P='Microsoft.PowerAutomateDesktop';        N='Power Automate';          D='데스크톱 자동화 도구';                C='ms'; R=$true}
    @{P='Microsoft.Todos';                       N='Microsoft To Do';         D='할 일 목록';                          C='ms'; R=$true}
    @{P='Microsoft.WindowsMaps';                 N='지도';                    D='Windows 지도';                        C='ms'; R=$true}
    @{P='Microsoft.ZuneVideo';                   N='영화 및 TV';              D='동영상 스토어/플레이어';              C='ms'; R=$true}
    @{P='Clipchamp.Clipchamp';                   N='Clipchamp';               D='동영상 편집기';                       C='ms'; R=$true}
    @{P='MicrosoftTeams';                        N='Teams (개인용)';          D='채팅 / 개인용 Teams';                 C='ms'; R=$true}
    @{P='MicrosoftCorporationII.MicrosoftFamily'; N='가족';                   D='Microsoft 가족 보호';                 C='ms'; R=$true}
    @{P='Microsoft.Windows.DevHome';             N='Dev Home';                D='개발자 대시보드';                     C='ms'; R=$true}
    @{P='microsoft.windowscommunicationsapps';   N='메일 및 일정';            D='지원이 종료된 메일/일정 앱';          C='ms'; R=$true}
    @{P='Microsoft.SkypeApp';                    N='Skype';                   D='서비스가 종료된 메신저';              C='ms'; R=$true}
    @{P='Microsoft.MixedReality.Portal';         N='혼합 현실 포털';          D='Windows Mixed Reality';               C='ms'; R=$true}
    @{P='Microsoft.Microsoft3DViewer';           N='3D 뷰어';                 D='3D 모델 뷰어';                        C='ms'; R=$true}
    @{P='Microsoft.3DBuilder';                   N='3D Builder';              D='3D 모델링';                           C='ms'; R=$true}
    @{P='Microsoft.Print3D';                     N='Print 3D';                D='3D 인쇄';                             C='ms'; R=$true}
    @{P='Microsoft.Office.OneNote';              N='OneNote (스토어 버전)';   D='Windows 10용 OneNote';                C='ms'; R=$true}
    @{P='Microsoft.Messaging';                   N='메시징';                  D='구형 메시지 앱';                      C='ms'; R=$true}
    @{P='Microsoft.OneConnect';                  N='모바일 요금제';           D='통신사 요금제 앱';                    C='ms'; R=$true}
    @{P='Microsoft.Wallet';                      N='Wallet';                  D='구형 결제 앱';                        C='ms'; R=$true}
    @{P='Microsoft.MicrosoftJournal';            N='Journal';                 D='펜 필기 앱';                          C='ms'; R=$true}
    @{P='Microsoft.Whiteboard';                  N='Whiteboard';              D='공동 작업 화이트보드';                C='ms'; R=$true}
    @{P='Microsoft.NetworkSpeedTest';            N='네트워크 속도 테스트';    D='Bing 속도 측정';                      C='ms'; R=$true}
    @{P='Microsoft.StartExperiencesApp';         N='Start 환경';              D='위젯/MSN 피드 구성 요소';             C='ms'; R=$true}
    @{P='Microsoft.Edge.GameAssist';             N='Edge Game Assist';        D='게임 중 Edge 오버레이';               C='ms'; R=$true}

    # --- 타사 프로모션 앱 ---
    @{P='SpotifyAB.SpotifyMusic';                N='Spotify';                 D='음악 스트리밍';                       C='third'; R=$true}
    @{P='Disney.*';                              N='Disney+';                 D='동영상 스트리밍';                     C='third'; R=$true}
    @{P='*Netflix*';                             N='Netflix';                 D='동영상 스트리밍';                     C='third'; R=$true}
    @{P='AmazonVideo.PrimeVideo';                N='Prime Video';             D='동영상 스트리밍';                     C='third'; R=$true}
    @{P='*TikTok*';                              N='TikTok';                  D='소셜 미디어';                         C='third'; R=$true}
    @{P='*Instagram*';                           N='Instagram';               D='소셜 미디어';                         C='third'; R=$true}
    @{P='*Facebook*';                            N='Facebook';                D='소셜 미디어';                         C='third'; R=$true}
    @{P='*Twitter*';                             N='Twitter / X';             D='소셜 미디어';                         C='third'; R=$true}
    @{P='*LinkedIn*';                            N='LinkedIn';                D='소셜 미디어';                         C='third'; R=$true}
    @{P='king.com.*';                            N='King 게임';               D='Candy Crush 등 프로모션 게임';        C='third'; R=$true}
    @{P='*Duolingo*';                            N='Duolingo';                D='언어 학습';                           C='third'; R=$true}
    @{P='*McAfee*';                              N='McAfee';                  D='백신 체험판';                         C='third'; R=$true}

    # --- 게임 / Xbox ---
    @{P='Microsoft.GamingApp';                   N='Xbox 앱';                 D='Game Pass / PC 게임 런처';            C='xbox'; R=$false}
    @{P='Microsoft.XboxApp';                     N='Xbox 본체 도우미';        D='구형 Xbox 앱';                        C='xbox'; R=$false}
    @{P='Microsoft.XboxGamingOverlay';           N='Xbox Game Bar';           D='Win+G 오버레이, 화면 녹화';           C='xbox'; R=$false}
    @{P='Microsoft.XboxGameOverlay';             N='Xbox Game Bar 플러그인';  D='게임 오버레이 구성 요소';             C='xbox'; R=$false}
    @{P='Microsoft.XboxSpeechToTextOverlay';     N='Xbox 음성 자막';          D='게임 채팅 음성 변환';                 C='xbox'; R=$false}
    @{P='Microsoft.XboxIdentityProvider';        N='Xbox 로그인 공급자';      D='Xbox Live 게임 로그인에 필요';        C='xbox'; R=$false}
    @{P='Microsoft.Xbox.TCUI';                   N='Xbox TCUI';               D='Xbox 친구/초대 UI';                   C='xbox'; R=$false}

    # --- 쓸 수도 있는 앱 ---
    @{P='Microsoft.OutlookForWindows';           N='Outlook (새 버전)';       D='메일 클라이언트';                     C='useful'; R=$false}
    @{P='MSTeams';                               N='Microsoft Teams';         D='회사/학교용 Teams';                   C='useful'; R=$false}
    @{P='Microsoft.YourPhone';                   N='휴대폰과 연결';           D='스마트폰 연동';                       C='useful'; R=$false}
    @{P='MicrosoftCorporationII.QuickAssist';    N='빠른 지원';               D='원격 지원 도구';                      C='useful'; R=$false}
    @{P='MicrosoftWindows.Client.WebExperience'; N='위젯';                    D='작업 표시줄 위젯 보드';               C='useful'; R=$false}
    @{P='Microsoft.MicrosoftStickyNotes';        N='스티커 메모';             D='바탕 화면 메모';                      C='useful'; R=$false}
    @{P='Microsoft.ZuneMusic';                   N='미디어 플레이어';         D='음악/동영상 플레이어';                C='useful'; R=$false}
    @{P='Microsoft.WindowsSoundRecorder';        N='녹음기';                  D='음성 녹음';                           C='useful'; R=$false}
    @{P='Microsoft.WindowsAlarms';               N='시계';                    D='알람, 타이머, 집중 세션';             C='useful'; R=$false}
    @{P='Microsoft.WindowsCamera';               N='카메라';                  D='웹캠 촬영';                           C='useful'; R=$false}
    @{P='Microsoft.Windows.Photos';              N='사진';                    D='기본 이미지 뷰어';                    C='useful'; R=$false}
    @{P='Microsoft.Paint';                       N='그림판';                  D='이미지 편집';                         C='useful'; R=$false}
    @{P='Microsoft.MSPaint';                     N='그림판 3D';               D='3D 이미지 편집';                      C='useful'; R=$false}
    @{P='Microsoft.ScreenSketch';                N='캡처 도구';               D='Win+Shift+S 화면 캡처';               C='useful'; R=$false}
    @{P='Microsoft.WindowsNotepad';              N='메모장';                  D='텍스트 편집기';                       C='useful'; R=$false}
    @{P='Microsoft.WindowsCalculator';           N='계산기';                  D='계산기';                              C='useful'; R=$false}
)

function Get-TargetApps {
    # 설치되어 있고 제거 가능한 패키지 중 목록에 해당하는 것만 반환
    $packages = $null
    if ($IsAdmin) { try { $packages = Get-AppxPackage -AllUsers -ErrorAction Stop } catch { } }
    if (-not $packages) { $packages = Get-AppxPackage }

    $names = $packages |
        Where-Object { -not $_.IsFramework -and -not $_.NonRemovable -and $_.SignatureKind -ne 'System' } |
        Select-Object -ExpandProperty Name -Unique

    $seen = @{}
    $found = foreach ($entry in $Catalog) {
        foreach ($name in $names) {
            if ($name -like $entry.P -and -not $seen.ContainsKey($name)) {
                $seen[$name] = $true
                $item = New-Object OmwAppItem
                $item.Name        = $name
                $item.DisplayName = $entry.N
                $item.Description = $entry.D
                $item.Category    = $Categories[$entry.C]
                $item.Recommended = $entry.R
                $item.IsChecked   = $entry.R
                $item
            }
        }
    }
    $order = @($Categories.Values)
    @($found | Sort-Object @{Expression = { $order.IndexOf($_.Category) } }, DisplayName)
}

# ---------------------------------------------------------------------------
# UI
# ---------------------------------------------------------------------------
[xml]$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Windows Cleaner" Width="780" Height="780" MinWidth="620" MinHeight="520"
        WindowStartupLocation="CenterScreen" Background="#F3F3F3" Foreground="#1B1B1B"
        FontFamily="Segoe UI, Malgun Gothic" FontSize="13.5" UseLayoutRounding="True" SnapsToDevicePixels="True">
  <Window.Resources>
    <SolidColorBrush x:Key="Accent" Color="#005FB8"/>
    <SolidColorBrush x:Key="Secondary" Color="#5F5F5F"/>
    <SolidColorBrush x:Key="Stroke" Color="#E5E5E5"/>

    <!-- 버튼: 기본 / 강조 / 배경 없는 버튼이 같은 템플릿을 씁니다 -->
    <Style x:Key="Btn" TargetType="Button">
      <Setter Property="Padding" Value="14,7"/>
      <Setter Property="Background" Value="White"/>
      <Setter Property="Foreground" Value="#1B1B1B"/>
      <Setter Property="BorderBrush" Value="#D6D6D6"/>
      <Setter Property="BorderThickness" Value="1"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Grid>
              <Border Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}"
                      BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="4"/>
              <Border x:Name="shade" Background="Black" Opacity="0" CornerRadius="4"/>
              <Border x:Name="focus" BorderBrush="#1B1B1B" BorderThickness="2" CornerRadius="5" Margin="-3" Visibility="Collapsed"/>
              <ContentPresenter Margin="{TemplateBinding Padding}" HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Grid>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="shade" Property="Opacity" Value="0.05"/></Trigger>
              <Trigger Property="IsPressed" Value="True"><Setter TargetName="shade" Property="Opacity" Value="0.1"/></Trigger>
              <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="focus" Property="Visibility" Value="Visible"/></Trigger>
              <Trigger Property="IsEnabled" Value="False"><Setter Property="Opacity" Value="0.4"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="AccentBtn" TargetType="Button" BasedOn="{StaticResource Btn}">
      <Setter Property="Background" Value="{StaticResource Accent}"/>
      <Setter Property="BorderBrush" Value="{StaticResource Accent}"/>
      <Setter Property="Foreground" Value="White"/>
      <Setter Property="Padding" Value="20,8"/>
      <Setter Property="MinWidth" Value="120"/>
    </Style>
    <Style x:Key="QuietBtn" TargetType="Button" BasedOn="{StaticResource Btn}">
      <Setter Property="Background" Value="Transparent"/>
      <Setter Property="BorderBrush" Value="Transparent"/>
      <Setter Property="Padding" Value="10,7"/>
    </Style>

    <!-- 체크박스 -->
    <Style x:Key="Check" TargetType="CheckBox">
      <Setter Property="FocusVisualStyle" Value="{x:Null}"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="CheckBox">
            <Grid Background="Transparent">
              <Grid.ColumnDefinitions>
                <ColumnDefinition Width="Auto"/>
                <ColumnDefinition Width="*"/>
              </Grid.ColumnDefinitions>
              <Border x:Name="focus" Width="24" Height="24" Margin="-3" CornerRadius="6" BorderBrush="#1B1B1B" BorderThickness="2" Visibility="Collapsed"/>
              <Border x:Name="box" Width="18" Height="18" CornerRadius="4" BorderThickness="1" BorderBrush="#8A8A8A"
                      Background="White" VerticalAlignment="Center">
                <Path x:Name="mark" Data="M 3.5,8 L 6.5,11 L 12.5,5" Stroke="White" StrokeThickness="1.6" Visibility="Collapsed"
                      StrokeStartLineCap="Round" StrokeEndLineCap="Round" StrokeLineJoin="Round"/>
              </Border>
              <ContentPresenter Grid.Column="1" Margin="12,0,0,0" VerticalAlignment="Center"/>
            </Grid>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="box" Property="BorderBrush" Value="#1B1B1B"/></Trigger>
              <Trigger Property="IsChecked" Value="True">
                <Setter TargetName="box" Property="Background" Value="{StaticResource Accent}"/>
                <Setter TargetName="box" Property="BorderBrush" Value="{StaticResource Accent}"/>
                <Setter TargetName="mark" Property="Visibility" Value="Visible"/>
              </Trigger>
              <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="focus" Property="Visibility" Value="Visible"/></Trigger>
              <Trigger Property="IsEnabled" Value="False"><Setter Property="Opacity" Value="0.4"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <!-- 검색 상자 -->
    <Style x:Key="Search" TargetType="TextBox">
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="TextBox">
            <Border x:Name="bd" Background="White" BorderBrush="#D6D6D6" BorderThickness="1" CornerRadius="4">
              <Grid>
                <Grid.ColumnDefinitions>
                  <ColumnDefinition Width="Auto"/>
                  <ColumnDefinition Width="*"/>
                </Grid.ColumnDefinitions>
                <TextBlock Text="&#xE721;" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets" FontSize="13"
                           Foreground="{StaticResource Secondary}" VerticalAlignment="Center" Margin="11,1,0,0"/>
                <TextBlock x:Name="hint" Grid.Column="1" Text="앱 검색" Foreground="#8A8A8A" Margin="10,0,0,0"
                           VerticalAlignment="Center" IsHitTestVisible="False" Visibility="Collapsed"/>
                <ScrollViewer x:Name="PART_ContentHost" Grid.Column="1" Margin="8,0,8,0" VerticalAlignment="Center"/>
              </Grid>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="Text" Value=""><Setter TargetName="hint" Property="Visibility" Value="Visible"/></Trigger>
              <Trigger Property="IsKeyboardFocused" Value="True">
                <Setter TargetName="bd" Property="BorderBrush" Value="{StaticResource Accent}"/>
              </Trigger>
              <Trigger Property="IsEnabled" Value="False"><Setter Property="Opacity" Value="0.4"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <!-- 얇은 스크롤 막대 -->
    <Style TargetType="ScrollBar">
      <Setter Property="Width" Value="10"/>
      <Setter Property="MinWidth" Value="10"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="ScrollBar">
            <Grid Background="Transparent">
              <Track x:Name="PART_Track" IsDirectionReversed="True">
                <Track.Thumb>
                  <Thumb>
                    <Thumb.Template>
                      <ControlTemplate TargetType="Thumb">
                        <Border Background="#B4B4B4" CornerRadius="3" Width="6" HorizontalAlignment="Center"/>
                      </ControlTemplate>
                    </Thumb.Template>
                  </Thumb>
                </Track.Thumb>
              </Track>
            </Grid>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
  </Window.Resources>

  <Grid Margin="28,22,28,22">
    <Grid.RowDefinitions>
      <RowDefinition Height="Auto"/>
      <RowDefinition Height="Auto"/>
      <RowDefinition Height="*"/>
      <RowDefinition Height="Auto"/>
      <RowDefinition Height="Auto"/>
    </Grid.RowDefinitions>

    <!-- 머리말 -->
    <DockPanel Grid.Row="0" Margin="0,0,0,20">
      <Button x:Name="BtnElevate" DockPanel.Dock="Right" Style="{StaticResource Btn}" VerticalAlignment="Top" Margin="0,4,0,0"
              Content="관리자로 다시 시작" ToolTip="모든 사용자 계정에서 제거하려면 관리자 권한이 필요합니다."/>
      <StackPanel Margin="0,0,20,0">
        <TextBlock Text="Windows Cleaner" FontSize="24" FontWeight="SemiBold"/>
        <TextBlock Foreground="{StaticResource Secondary}" TextWrapping="Wrap" Margin="0,4,0,0"
                   Text="필요 없는 기본 앱을 골라 한 번에 제거합니다."/>
      </StackPanel>
    </DockPanel>

    <!-- 검색과 선택 -->
    <DockPanel Grid.Row="1" Margin="0,0,0,18">
      <TextBox x:Name="TxtSearch" DockPanel.Dock="Left" Width="240" Height="34" Style="{StaticResource Search}"/>
      <StackPanel Orientation="Horizontal" HorizontalAlignment="Right">
        <Button x:Name="BtnRecommended" Style="{StaticResource QuietBtn}" Content="권장만 선택"/>
        <Button x:Name="BtnAll" Style="{StaticResource QuietBtn}" Content="모두 선택"/>
        <Button x:Name="BtnNone" Style="{StaticResource QuietBtn}" Content="선택 해제"/>
        <Button x:Name="BtnRefresh" Style="{StaticResource QuietBtn}" ToolTip="새로 고침" AutomationProperties.Name="새로 고침">
          <TextBlock Text="&#xE72C;" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets" FontSize="14" Margin="0,2,0,1"/>
        </Button>
      </StackPanel>
    </DockPanel>

    <!-- 앱 목록 -->
    <Grid Grid.Row="2">
      <ScrollViewer VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled" Margin="0,0,-16,0" Padding="0,0,16,0">
        <ItemsControl x:Name="AppList" Focusable="False">
          <ItemsControl.GroupStyle>
            <GroupStyle>
              <GroupStyle.ContainerStyle>
                <Style TargetType="GroupItem">
                  <Setter Property="Template">
                    <Setter.Value>
                      <ControlTemplate TargetType="GroupItem">
                        <StackPanel Margin="0,0,0,22">
                          <StackPanel Orientation="Horizontal" Margin="2,0,0,8">
                            <TextBlock Text="{Binding Name}" FontWeight="SemiBold"/>
                            <TextBlock Text="{Binding ItemCount}" Foreground="#8A8A8A" Margin="8,0,0,0"/>
                          </StackPanel>
                          <Border Background="White" BorderBrush="{StaticResource Stroke}" BorderThickness="1" CornerRadius="8">
                            <Border ClipToBounds="True">
                              <ItemsPresenter Margin="0,-1,0,0"/>
                            </Border>
                          </Border>
                        </StackPanel>
                      </ControlTemplate>
                    </Setter.Value>
                  </Setter>
                </Style>
              </GroupStyle.ContainerStyle>
            </GroupStyle>
          </ItemsControl.GroupStyle>
          <ItemsControl.ItemTemplate>
            <DataTemplate>
              <Border BorderBrush="#EFEFEF" BorderThickness="0,1,0,0" Padding="16,11">
                <CheckBox Style="{StaticResource Check}" IsChecked="{Binding IsChecked, Mode=TwoWay}" ToolTip="{Binding Name}">
                  <StackPanel>
                    <TextBlock Text="{Binding DisplayName}"/>
                    <TextBlock Text="{Binding Description}" Foreground="{StaticResource Secondary}" FontSize="12" Margin="0,1,0,0"/>
                  </StackPanel>
                </CheckBox>
              </Border>
            </DataTemplate>
          </ItemsControl.ItemTemplate>
        </ItemsControl>
      </ScrollViewer>
      <TextBlock x:Name="TxtEmpty" Visibility="Collapsed" HorizontalAlignment="Center" VerticalAlignment="Center"
                 Foreground="{StaticResource Secondary}"/>
    </Grid>

    <!-- 진행 상황과 기록: 제거를 시작하면 나타납니다 -->
    <Border x:Name="LogCard" Grid.Row="3" Visibility="Collapsed" Margin="0,16,0,0" Background="White"
            BorderBrush="{StaticResource Stroke}" BorderThickness="1" CornerRadius="8">
      <StackPanel>
        <ProgressBar x:Name="Progress" Height="3" Minimum="0" Maximum="1" Value="0" Margin="12,0"
                     Foreground="{StaticResource Accent}" Background="Transparent" BorderThickness="0"/>
        <TextBox x:Name="TxtLog" Height="104" IsReadOnly="True" TextWrapping="Wrap" VerticalScrollBarVisibility="Auto"
                 Background="Transparent" BorderThickness="0" Padding="12,6,6,10" FontSize="12"
                 Foreground="{StaticResource Secondary}"/>
      </StackPanel>
    </Border>

    <!-- 옵션과 실행 -->
    <Grid Grid.Row="4" Margin="0,18,0,0">
      <Grid.ColumnDefinitions>
        <ColumnDefinition Width="*"/>
        <ColumnDefinition Width="Auto"/>
        <ColumnDefinition Width="Auto"/>
      </Grid.ColumnDefinitions>
      <WrapPanel VerticalAlignment="Center">
        <CheckBox x:Name="ChkDryRun" Style="{StaticResource Check}" Margin="0,4,24,4" Content="시험 실행"
                  ToolTip="실제로 제거하지 않고 어떤 앱이 제거될지만 기록합니다."/>
        <CheckBox x:Name="ChkAllUsers" Style="{StaticResource Check}" Margin="0,4,24,4" Content="모든 사용자 계정에서 제거"/>
        <CheckBox x:Name="ChkProvisioned" Style="{StaticResource Check}" Margin="0,4,24,4" Content="새 계정에 다시 설치 방지"/>
      </WrapPanel>
      <TextBlock x:Name="TxtStatus" Grid.Column="1" VerticalAlignment="Center" Margin="0,0,16,0"
                 Foreground="{StaticResource Secondary}"/>
      <Button x:Name="BtnRemove" Grid.Column="2" Style="{StaticResource AccentBtn}" Content="앱 제거"/>
    </Grid>
  </Grid>
</Window>
'@

$window = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $xaml))
$ui = @{}
foreach ($n in 'BtnElevate','TxtSearch','BtnRecommended','BtnAll','BtnNone','BtnRefresh','AppList','TxtEmpty',
               'ChkAllUsers','ChkProvisioned','ChkDryRun','LogCard','TxtLog','TxtStatus','Progress','BtnRemove') {
    $ui[$n] = $window.FindName($n)
}

$script:Items   = New-Object 'System.Collections.ObjectModel.ObservableCollection[object]'
$script:Busy    = $false
$script:Worker  = $null
$script:Queue   = New-Object 'System.Collections.Concurrent.ConcurrentQueue[object]'

$view = [System.Windows.Data.CollectionViewSource]::GetDefaultView($script:Items)
$view.GroupDescriptions.Add((New-Object System.Windows.Data.PropertyGroupDescription 'Category'))
$view.Filter = [Predicate[object]] {
    param($item)
    $q = $ui.TxtSearch.Text.Trim()
    if (-not $q) { return $true }
    return ($item.DisplayName.IndexOf($q, [StringComparison]::OrdinalIgnoreCase) -ge 0) -or
           ($item.Name.IndexOf($q, [StringComparison]::OrdinalIgnoreCase) -ge 0) -or
           ($item.Description.IndexOf($q, [StringComparison]::OrdinalIgnoreCase) -ge 0)
}
$ui.AppList.ItemsSource = $view

function Write-Log([string]$text) {
    $line = "[{0:HH:mm:ss}] {1}`r`n" -f (Get-Date), $text
    $ui.TxtLog.AppendText($line)
    $ui.TxtLog.ScrollToEnd()
}

function Update-Status {
    if ($script:Busy) { return }
    $selected = @($script:Items | Where-Object IsChecked).Count
    $ui.TxtStatus.Text = if ($script:Items.Count) { "$($script:Items.Count)개 중 ${selected}개 선택" } else { '' }
    $ui.BtnRemove.Content = if ($selected) { "앱 ${selected}개 제거" } else { '앱 제거' }
    $ui.BtnRemove.IsEnabled = $selected -gt 0
}

function Update-Empty {
    $query = $ui.TxtSearch.Text.Trim()
    if (-not $script:Items.Count) {
        $ui.TxtEmpty.Text = '제거할 기본 앱이 남아 있지 않습니다.'
        $ui.TxtEmpty.Visibility = 'Visible'
    } elseif ($view.IsEmpty) {
        $ui.TxtEmpty.Text = "'$query'와 일치하는 앱이 없습니다."
        $ui.TxtEmpty.Visibility = 'Visible'
    } else {
        $ui.TxtEmpty.Visibility = 'Collapsed'
    }
}

function Update-AppList {
    $window.Cursor = [System.Windows.Input.Cursors]::Wait
    try {
        $script:Items.Clear()
        foreach ($app in Get-TargetApps) { $script:Items.Add($app) }
    } finally { $window.Cursor = $null }
    Update-Empty
    Update-Status
}

function Set-Busy([bool]$busy) {
    $script:Busy = $busy
    foreach ($n in 'BtnRecommended','BtnAll','BtnNone','BtnRefresh','BtnRemove','AppList','TxtSearch',
                   'ChkDryRun','BtnElevate') { $ui[$n].IsEnabled = -not $busy }
    $ui.Progress.Visibility      = if ($busy) { 'Visible' } else { 'Hidden' }
    $ui.ChkAllUsers.IsEnabled    = (-not $busy) -and $IsAdmin
    $ui.ChkProvisioned.IsEnabled = (-not $busy) -and $IsAdmin
}

# 백그라운드에서 실행되는 제거 작업. UI에는 큐로만 결과를 전달합니다.
$WorkerScript = {
    param($apps, $opts, $queue)
    $ErrorActionPreference = 'Stop'
    $ProgressPreference = 'SilentlyContinue'
    $ok = 0; $failed = 0; $index = 0

    $provisioned = @()
    if ($opts.Provisioned) {
        try { $provisioned = @(Get-AppxProvisionedPackage -Online) }
        catch { $queue.Enqueue(@{ Type = 'log'; Text = "프로비전 패키지 목록을 읽지 못했습니다: $($_.Exception.Message)" }) }
    }

    foreach ($app in $apps) {
        $index++
        $label = "$($app.DisplayName) ($($app.Name))"
        try {
            $packages = if ($opts.AllUsers) { @(Get-AppxPackage -AllUsers -Name $app.Name) }
                        else { @(Get-AppxPackage -Name $app.Name) }
            $prov = @($provisioned | Where-Object { $_.DisplayName -eq $app.Name })

            if ($opts.DryRun) {
                $queue.Enqueue(@{ Type = 'log'; Text = "[시험] $label - 패키지 $($packages.Count)개, 프로비전 $($prov.Count)개 제거 예정" })
            } else {
                foreach ($p in $packages) {
                    if ($opts.AllUsers) { Remove-AppxPackage -Package $p.PackageFullName -AllUsers }
                    else { Remove-AppxPackage -Package $p.PackageFullName }
                }
                foreach ($p in $prov) {
                    Remove-AppxProvisionedPackage -Online -PackageName $p.PackageName | Out-Null
                }
                $queue.Enqueue(@{ Type = 'log'; Text = "제거 완료: $label" })
            }
            $ok++
        } catch {
            $failed++
            $message = ($_.Exception.Message -split "`r?`n")[0]
            $queue.Enqueue(@{ Type = 'log'; Text = "실패: $label - $message" })
        }
        $queue.Enqueue(@{ Type = 'progress'; Value = $index / $apps.Count; Text = "$index / $($apps.Count) 처리 중" })
    }
    $queue.Enqueue(@{ Type = 'done'; Ok = $ok; Failed = $failed })
}

function Start-Removal {
    $selected = @($script:Items | Where-Object IsChecked)
    if (-not $selected.Count) { return }

    $opts = @{
        AllUsers    = $IsAdmin -and [bool]$ui.ChkAllUsers.IsChecked
        Provisioned = $IsAdmin -and [bool]$ui.ChkProvisioned.IsChecked
        DryRun      = [bool]$ui.ChkDryRun.IsChecked
    }

    if (-not $opts.DryRun) {
        $names = ($selected | Select-Object -First 12 | ForEach-Object { "  - $($_.DisplayName)" }) -join "`n"
        if ($selected.Count -gt 12) { $names += "`n  ... 외 $($selected.Count - 12)개" }
        $answer = [System.Windows.MessageBox]::Show($window,
            "선택한 앱 $($selected.Count)개를 제거합니다.`n`n$names`n`n제거한 앱은 Microsoft Store에서 다시 설치할 수 있습니다. 계속할까요?",
            '앱 제거 확인', 'YesNo', 'Warning', 'No')
        if ($answer -ne 'Yes') { return }
    }

    Set-Busy $true
    $ui.LogCard.Visibility = 'Visible'
    $ui.Progress.Value = 0
    $ui.TxtStatus.Text = '시작하는 중'
    Write-Log ("{0}개 앱 {1} 시작" -f $selected.Count, $(if ($opts.DryRun) { '시험 실행' } else { '제거' }))

    $apps = @($selected | ForEach-Object { @{ Name = $_.Name; DisplayName = $_.DisplayName } })
    $ps = [powershell]::Create()
    [void]$ps.AddScript($WorkerScript).AddArgument($apps).AddArgument($opts).AddArgument($script:Queue)
    $script:Worker = @{ PowerShell = $ps; Handle = $ps.BeginInvoke(); DryRun = $opts.DryRun }
}

# 작업 큐를 UI 스레드에서 비우는 타이머
$timer = New-Object System.Windows.Threading.DispatcherTimer
$timer.Interval = [TimeSpan]::FromMilliseconds(100)
$timer.Add_Tick({
    $msg = $null
    while ($script:Queue.TryDequeue([ref]$msg)) {
        switch ($msg.Type) {
            'log'      { Write-Log $msg.Text }
            'progress' { $ui.Progress.Value = $msg.Value; $ui.TxtStatus.Text = $msg.Text }
            'done' {
                $wasDryRun = $script:Worker.DryRun
                try { $script:Worker.PowerShell.EndInvoke($script:Worker.Handle) } catch { Write-Log "오류: $($_.Exception.Message)" }
                $script:Worker.PowerShell.Dispose()
                $script:Worker = $null
                Write-Log "끝 - 성공 $($msg.Ok)개, 실패 $($msg.Failed)개"
                Set-Busy $false
                if (-not $wasDryRun) { Update-AppList } else { Update-Status }
            }
        }
    }
    # 작업이 'done' 없이 죽은 경우 UI가 잠긴 채로 남지 않게 함
    if ($script:Worker -and $script:Worker.Handle.IsCompleted -and $script:Queue.IsEmpty) {
        try { $script:Worker.PowerShell.EndInvoke($script:Worker.Handle) } catch { Write-Log "오류: $($_.Exception.Message)" }
        $script:Worker.PowerShell.Dispose()
        $script:Worker = $null
        Set-Busy $false
        Update-AppList
    }
})

# --- 이벤트 ---
$toggled = [System.Windows.RoutedEventHandler] { Update-Status }
$ui.AppList.AddHandler([System.Windows.Controls.Primitives.ToggleButton]::CheckedEvent, $toggled)
$ui.AppList.AddHandler([System.Windows.Controls.Primitives.ToggleButton]::UncheckedEvent, $toggled)

$ui.BtnRecommended.Add_Click({ foreach ($i in $script:Items) { $i.IsChecked = $i.Recommended }; Update-Status })
$ui.BtnAll.Add_Click({ foreach ($i in $view) { $i.IsChecked = $true }; Update-Status })
$ui.BtnNone.Add_Click({ foreach ($i in $script:Items) { $i.IsChecked = $false }; Update-Status })
$ui.BtnRefresh.Add_Click({ Update-AppList })
$ui.TxtSearch.Add_TextChanged({ $view.Refresh(); Update-Empty })
$ui.BtnRemove.Add_Click({ Start-Removal })

$ui.BtnElevate.Add_Click({
    try {
        Start-Process -FilePath 'powershell.exe' -Verb RunAs -WindowStyle Hidden -ArgumentList @(
            '-NoProfile', '-ExecutionPolicy', 'Bypass', '-WindowStyle', 'Hidden', '-File', "`"$PSCommandPath`"")
        $window.Close()
    } catch {
        # UAC 창에서 취소한 경우: 그대로 계속 사용
    }
})

$window.Add_Closing({
    param($s, $e)
    if ($script:Busy) {
        $e.Cancel = $true
        [void][System.Windows.MessageBox]::Show($window, '제거 작업이 끝날 때까지 기다려 주세요.', 'Windows Cleaner', 'OK', 'Information')
    }
})

# --- 시작 ---
$ui.ChkDryRun.IsChecked = [bool]$DryRun
if ($IsAdmin) {
    $ui.BtnElevate.Visibility = 'Collapsed'
    $ui.ChkProvisioned.IsChecked = $true
    $window.Title += ' (관리자)'
} else {
    # 관리자 전용 옵션은 일반 권한에서는 보이지 않게 함
    $ui.ChkAllUsers.Visibility = 'Collapsed'
    $ui.ChkProvisioned.Visibility = 'Collapsed'
}

$window.Add_ContentRendered({
    Update-AppList
    $timer.Start()
})

[void]$window.ShowDialog()
$timer.Stop()
