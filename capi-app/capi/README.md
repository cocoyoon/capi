[iOS 앱 개발 명세서] '자산 성장' 포트폴리오 트래커 (v1.0)
문서 버전: 1.0
담당 팀: iOS 클라이언트 팀
기술 스택: SwiftUI, Swift Concurrency, Combine
목표: 백엔드 API와 연동하여 사용자에게 직관적이고 매끄러운 포트폴리오 관리 경험을 제공하는 네이티브 iOS 앱을 개발합니다.
1. 앱 구조 및 기술 가이드
UI 프레임워크: SwiftUI. 화면 전환과 상태 관리를 위해 MVVM(Model-View-ViewModel) 아키텍처를 권장합니다.
상태 관리: @StateObject, @ObservedObject, @EnvironmentObject를 사용하여 뷰와 뷰모델 간의 데이터 흐름을 관리합니다.
네트워킹: URLSession과 async/await를 사용하는 APIService 싱글턴 클래스를 구현하여 모든 네트워크 요청을 중앙에서 관리합니다. Codable을 사용하여 JSON 직렬화/역직렬화를 처리합니다.
인증: 로그인 성공 시 받은 JWT는 **Keychain**에 안전하게 저장하고, API 요청 시 Authorization 헤더에 담아 전송합니다.
2. API 연동 계약 (API Contract)
Base URL: 백엔드 팀에서 제공하는 URL (e.g., https://your-api-server.com/api/v1)
주요 엔드포인트:
POST /auth/register, POST /auth/login
GET /portfolio
POST /portfolio/assets
PUT /portfolio/assets/{id}, DELETE /portfolio/assets/{id}
GET /market/price?tickers=...
GET /market/news?ticker=...
POST /pro/dca-simulation
GET /pro/hedging-recommendations
3. 화면별 기능 명세 (Screen-by-Screen)
3.1. 온보딩 / 인증 (Onboarding / Auth)
뷰: LoginView, RegisterView
기능: 이메일/비밀번호 입력 폼, 유효성 검사, 로그인/회원가입 API 호출. 성공 시 JWT를 Keychain에 저장하고 대시보드 화면으로 전환.
3.2. 대시보드 (DashboardView)
뷰모델: DashboardViewModel
기능:
화면 진입 시 GET /portfolio를 호출하여 자산 목록 로드.
보유 자산의 티커들을 모아 GET /market/price를 호출, 현재가를 받아와 총 자산 및 수익률 계산.
총 자산 변화를 보여주는 Swift Charts 그래프 구현.
자산 목록을 List로 표시. 각 Row는 AssetRowView로 재사용.
List의 onDelete 수정자를 사용하여 자산 삭제 기능(DELETE /portfolio/assets/{id}) 구현.
3.3. 자산 추가/편집 (AddEditAssetView)
뷰모델: AddEditAssetViewModel
기능:
Picker를 이용해 자산 유형('주식', '암호화폐', '직접입력') 선택.
자산명, 티커, 수량, 평단가 입력 폼.
'저장' 버튼 클릭 시, 신규 자산이면 POST /portfolio/assets, 기존 자산 수정이면 PUT /portfolio/assets/{id} 호출.
3.4. PRO 기능 화면
구현 전제: 사용자의 구독 상태(user.subscription_tier)에 따라 접근을 제어. UI 상에서 자물쇠 아이콘 등으로 유료 기능임을 표시.
DCA 시뮬레이터 (DCASimulatorView):
Slider와 TextField로 파라미터 입력.
POST /pro/dca-simulation 호출 후 반환된 데이터를 Swift Charts로 시각화.
자산 추천 (RecommendationView):
GET /pro/hedging-recommendations 호출.
추천 자산 목록을 카드 형태의 UI로 표시.
3.5. 설정 (SettingsView)
기능:
PRO 업그레이드 버튼: StoreKit 2를 연동하여 인앱 결제(IAP) 구현.
로그아웃: Keychain에서 JWT 삭제 후 로그인 화면으로 전환.
4. iOS 개발 우선순위
Sprint 1: 프로젝트 설정, MVVM 구조 확립, APIService 및 Keychain 유틸리티 구현.
Sprint 2: 로그인/회원가입 화면 및 인증 로직 구현.
Sprint 3: 대시보드 UI 구현. 백엔드 API와 연동하여 포트폴리오 목록 및 실시간 가치 표시.
Sprint 4: 자산 추가/수정/삭제 화면 및 전체 기능 플로우 완성.
Sprint 5: PRO 기능 화면(DCA, 추천) 및 StoreKit 결제 연동 구현. 최종 UI/UX 폴리싱 및 테스트.
