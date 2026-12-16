# SteamPipe 업로드 예시

이 폴더의 `.vdf` 파일들은 SteamPipe 빌드 업로드에 사용하는 템플릿이다. 플레이스홀더(`APP_ID` 등) 상태이므로 그대로는 실행되지 않으며, 실제 프로젝트 값으로 복사·수정한 뒤 사용한다(`steamcmd`는 별도 설치).

## 사용 순서

1. `app_build.example.vdf`와 배포할 OS의 `depot_*.example.vdf`(`windows` / `macos` / `linux`)를 로컬 작업 폴더로 복사한다(배포하지 않는 OS의 Depot 항목은 `app_build`에서 삭제).
2. `APP_ID`, `WINDOWS_DEPOT_ID`, `MACOS_DEPOT_ID`, `LINUX_DEPOT_ID`를 Steamworks에서 발급받은 실제 번호로 바꾼다.
3. **Windows**: `Windows Steam` export 폴더 안의 모든 파일을 `build/steam-content/windows/`에 복사한다.
4. **macOS**: `macOS Steam` 결과물 ZIP의 압축을 풀어 나온 `.app` 번들을 `build/steam-content/macos/`에 둔다(ZIP 파일 자체를 올리지 않음).
5. **Linux**(preset을 추가한 경우): `Linux Steam` export 폴더 안의 실행 파일과 `.pck`를 `build/steam-content/linux/`에 복사한다.
6. VDF 파일을 다른 경로에 두었다면 `ContentRoot`, `BuildOutput`, 하위 Depot VDF 상대 경로를 그 위치에 맞게 수정한다.
7. 처음에는 `"Preview" "1"` 상태로 드라이런(Dry-run)을 돌려 파일 매핑을 점검한 뒤, 실제 업로드 시 `"0"`으로 바꾼다.
8. Steamworks에서 OS별 Launch Option과 비공개 테스트 브랜치를 연결하고 Steam 클라이언트로 내려받아 실행을 확인한다.

실수로 즉시 출시되는 일을 막기 위해 예시 파일에는 `SetLive` 항목을 넣지 않았다. 계정 비밀번호나 인증 토큰은 VDF에 적지 않는다. `steamcmd` 로그인과 브랜치 배포 방법은 [SteamPipe 공식 문서](https://partner.steamgames.com/doc/sdk/uploading) 및 [PC 배포 안내](../DISTRIBUTION.md)를 참고한다.
