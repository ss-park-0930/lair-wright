# 몬스터 이미지 및 스프라이트 제작 지침

이 문서는 탑다운 전투에서 사용하는 몬스터 이미지, 제자리 대기·이동·공격 스프라이트, 피격 효과와 선택 외곽선을 일관되게 제작하기 위한 지침이다. 게임 규칙이나 밸런스 수치는 다루지 않는다.

## 1. 시각 방향

- 작은 화면에서도 종류와 행동을 구분할 수 있는 강한 실루엣을 우선한다.
- 완전한 탑뷰가 아니라 캐릭터의 앞면이 조금 보이는 3/4 탑다운 시점을 사용한다.
- 몸체는 어두운 색을 중심으로 구성하고 얼굴, 눈, 약점 등 한 부분에만 높은 명도를 사용한다.
- 매끈한 벡터보다 거친 붓 자국이 남는 손그림 래스터 표현을 사용한다.
- 외곽선은 몸체보다 훨씬 어둡게 칠한다.
- 좌우를 완전히 대칭으로 만들지 않는다. 팔다리 길이, 가시, 눈의 간격에 작은 차이를 둔다.
- 특정 상용 게임의 몬스터를 그대로 복제하거나 트레이싱하지 않는다. 관찰 가능한 색, 명암, 시점, 실루엣 원칙만 참고해 독자적인 형태를 만든다.

## 2. 형태 설계

몬스터 하나는 다음과 같은 큰 덩어리부터 설계한다.

1. 몸통
2. 머리 또는 얼굴 면
3. 주 공격 기관
4. 보조 팔다리
5. 가시, 뿔, 등딱지 같은 식별 요소
6. 발광하는 눈 또는 약점

검은색 실루엣만 보아도 몬스터 종류를 알아볼 수 있어야 한다. 실제 게임 크기로 축소했을 때 보이지 않는 무늬와 장식은 제거한다.

현재 Thornback Crawler의 형태 언어는 다음과 같다.

- 낮고 둥근 가시 등딱지
- 크게 발달한 앞 집게 두 개
- 상대적으로 가는 뒷다리 네 개
- 비대칭으로 배치된 등 가시
- 왕관처럼 불규칙하게 배치된 발광 눈 다섯 개

## 3. 기본 색상 원칙

검붉은 몬스터를 제작할 때 사용할 수 있는 기준 팔레트다. 새로운 종은 색을 변경할 수 있지만 명도 단계의 관계는 유지한다.

| 용도 | 기준 색상 |
| --- | --- |
| 외곽선 | `#100607` |
| 깊은 그림자 | `#1D0709` |
| 몸체 | `#400B10` |
| 밝은 면 | `#73151D` |
| 발광 주변부 | `#A51B2E` |
| 발광 중심 | `#FF4058` |

그림자 면적을 충분히 확보하고 밝은 색은 얼굴이나 공격 기관에 집중한다. 밝은 배경이 아니라 실제 전투 배경 위에서 가독성을 확인한다.

## 4. 스프라이트 시트 규격

새로 제작하거나 기존 자산을 확장하는 몬스터의 확정 규격은 다음과 같다.

- 파일 형식: 실제 알파 채널이 포함된 PNG
- 시트 크기: 2048×2048px
- 배열: 4열×4행
- 단일 프레임: 512×512px
- 0번 행: 제자리 대기 4프레임
- 1번 행: 이동 4프레임
- 2번 행: 공격 4프레임
- 3번 행: 전투불능 4프레임
- 모든 프레임에서 카메라 각도, 크기, 조명, 해부 구조를 유지한다.
- 모든 프레임의 논리 앵커를 `(256px, 416px)`에 맞춘다.
- 모든 비투명·반투명 픽셀은 셀의 각 경계에서 최소 `32px` 떨어뜨린다.
- 몸통은 가급적 X `96~416px`, Y `80~432px`의 권장 몸체 영역에 둔다.
- 무기, 긴 팔다리, 공격 잔상과 쓰러진 몸체만 X/Y `32~480px`의 확장 영역을 사용한다.
- 팔다리와 공격 잔상이 프레임 경계에서 잘리지 않도록 충분한 여백을 남긴다.
- 격자선, 프레임 번호, 레이블, 워터마크를 이미지에 포함하지 않는다.
- 투명 영역을 체크무늬 RGB 이미지로 저장하지 않는다.

시트 경로와 이름은 다음 형식을 따른다.

```text
assets/battle/enemies/<monster_id>/<monster_id>_sheet.png
```

기존 4×2 또는 4×3 시트는 전투불능 행 또는 대기 행이 없는 이전 규격으로 취급한다. 새 콘텐츠에 사용하기 전 4×4 시트로 확장한다. 확장 전 임시 미리보기에서는 이동 첫 프레임을 정지 대기 자세로 사용할 수 있지만 최종 자산에서는 별도의 대기 행과 전투불능 행을 제작한다.

### 4.1 기준점 및 프레임 안전 영역

프레임의 사각형 중심이 아니라 몬스터가 바닥에 닿는 발 기준선을 공통 앵커로 사용한다. 대기, 이동과 공격 행의 투명 여백이 달라도 화면상의 발 위치는 바뀌지 않아야 한다.

- 각 행과 프레임의 비투명 픽셀 경계를 측정한다.
- 모든 상태에 공통으로 사용할 발 기준선 Y를 정한다.
- 행마다 실제 발 기준선이 다르면 그 차이를 렌더링 오프셋으로 보정한다.
- 프레임 중심이나 전체 셀 높이가 같다는 이유만으로 같은 위치에 그리지 않는다.
- 공격 잔상을 포함한 모든 비투명 픽셀과 셀 경계 사이에 안전한 투명 여백을 둔다.
- 선형 필터링을 사용할 때 이웃 프레임이 섞이지 않도록 source region을 셀 경계보다 안쪽으로 제한한다.
- `draw_texture_rect_region()`을 사용할 때 UV 클리핑을 활성화한다.
- 좌우 반전은 기준점과 source region 계산이 끝난 뒤 적용한다.
- 경계에 붙은 고립된 검은 픽셀, 반투명 얼룩과 생성 잔여물을 검사하고 렌더링 영역에서 제외하거나 원본에서 제거한다.

현재 Thornback Crawler의 확인된 보정값은 다음과 같다. 이 값은 해당 자산에만 적용하며 새 몬스터에는 비투명 경계를 다시 측정한다.

| 항목 | 값 |
| --- | --- |
| 이동 발 기준선 | `404px` |
| 공격 발 기준선 | `344px` |
| 공격 행 Y 보정 | `+60px` |
| source 시작 안전 여백 | 좌 `16px`, 상 `2px` |
| source 끝 안전 여백 | 우 `32px`, 하 `2px` |

현재 4×2 Thornback Crawler 시트의 실제 알파 경계를 측정한 결과는 다음과 같다.

| 행 | 가장 작은 좌 여백 | 가장 작은 상 여백 | 가장 작은 우 여백 | 가장 작은 하 여백 |
| --- | ---: | ---: | ---: | ---: |
| 이동 | `23px` | `127px` | `17px` | `102px` |
| 공격 | `0px` | `72px` | `0px` | `123px` |

공격 2·3프레임은 좌우 셀 경계에 실제 픽셀이 닿으므로 기존 `384×512px` 셀을 최종 규격으로 재사용하지 않는다. Thornback Crawler를 새 규격으로 이전할 때는 원본 크기를 바꾸지 않고 다음 오프셋으로 `512×512px` 셀에 배치한다.

| 원본 행 | 새 행 | 셀 내부 오프셋 | 결과 기준선 |
| --- | --- | --- | --- |
| 이동 | 1번 행 | X `+64px`, Y `+12px` | `416px` |
| 공격 | 2번 행 | X `+64px`, Y `+72px` | `416px` |

이 배치는 공격 프레임의 좌우에 각각 `64px`의 투명 여백을 새로 확보하고, 이동·공격의 기존 발 기준선을 공통 앵커 Y `416px`에 맞춘다. 새 대기 행과 전투불능 행도 같은 앵커를 사용한다.

신규 시트는 가능한 한 이미지 자체에서 세 행의 발 기준선을 맞춘다. 렌더러의 행별 보정은 생성 결과의 작은 차이를 흡수하는 안전장치로 사용하고, 크게 어긋난 자산을 그대로 수용하는 수단으로 사용하지 않는다.

## 5. 제자리 대기 애니메이션

방에서 적이 차단됐거나 공격 사이의 재사용 대기시간을 보내는 동안 제자리 대기 애니메이션을 재생한다.

- 기본 자세를 유지하면서 호흡, 몸통의 미세한 들썩임, 팔다리의 긴장 변화를 표현한다.
- 이동 애니메이션처럼 크게 팔다리를 교차시키지 않는다.
- 몸의 바닥 접점과 중심 위치가 흔들리지 않게 한다.
- 네 프레임이 자연스럽게 반복되도록 첫 프레임과 마지막 프레임의 차이를 작게 만든다.
- 공격 준비 자세와 혼동되지 않도록 공격 기관을 과도하게 뒤로 당기지 않는다.
- 개체 ID를 이용해 시작 프레임을 분산해 여러 몬스터가 동시에 숨 쉬는 느낌을 피한다.
- 기본 재생 속도는 초당 약 3~5프레임을 기준으로 한다.

상태 선택의 기본 원칙은 다음과 같다.

- 경로를 따라 움직이는 중: 이동
- 방에 머물지만 공격 준비 구간이 아닌 경우: 제자리 대기
- 공격 준비, 타격, 회복 구간: 공격

## 6. 이동 애니메이션

- 서로 반대쪽에 있는 팔다리를 번갈아 움직인다.
- 몸통을 1~2px 정도 위아래로 움직이는 느낌을 준다.
- 착지 프레임에서 몸통을 아주 조금 넓게 만든다.
- 실루엣의 바깥쪽 팔다리가 프레임마다 분명히 달라져야 한다.
- 기본 재생 속도는 초당 약 7프레임을 기준으로 한다.
- 여러 몬스터가 동시에 등장하면 개체 ID를 이용해 시작 프레임을 분산한다.
- 이동 방향의 X축이 바뀌면 스프라이트를 좌우 반전한다.

좌우 반전 시에도 광원이 부자연스럽지 않도록 강한 측면광은 피하고 위쪽 중앙에서 오는 약한 조명을 사용한다.

## 7. 공격 애니메이션

공격 4프레임은 다음 역할을 가진다.

1. 기본 공격 자세
2. 힘을 모으는 준비 자세
3. 공격 기관이 가장 멀리 뻗는 타격 자세
4. 원래 자세로 돌아오는 회복 자세

실제 피해 계산과 애니메이션 상태는 분리한다. 도메인 시뮬레이션이 제공하는 공격 대기 시간이나 공격 발생 이벤트를 프레젠테이션 계층에서 읽어 적절한 프레임을 선택한다. 공격 사이의 긴 대기 구간에는 공격 첫 프레임을 고정하지 말고 제자리 대기 행을 재생한다. 시각 효과를 위해 기존 피해량, 공격 주기 또는 전투 규칙을 변경하지 않는다.

공격이 앞으로 쏠리는 느낌을 주려면 공격 기관뿐 아니라 몸통의 질량 중심도 타격 방향으로 이동해야 한다.

- 기본 자세와 타격 자세의 몸통 또는 알파 중심 X를 비교해 뒤로 밀리지 않는지 확인한다.
- 원본 프레임의 몸통이 뒤로 이동하면 진행 방향 벡터를 따라 프레젠테이션 전용 런지 오프셋을 적용한다.
- Thornback Crawler의 현재 기준값은 준비 `2px`, 타격 `14px`, 회복 `6px`이며 표시 배율을 곱해 적용한다.
- 런지 오프셋은 렌더링 위치에만 적용하고 실제 맵 위치, 경로 진행도, 공격 범위와 판정을 변경하지 않는다.
- 오른쪽 공격과 좌우 반전된 왼쪽 공격 모두 목표 방향으로 전진하는지 확인한다.

## 8. 전투불능 애니메이션

전투불능은 HP가 0이 되어 도메인 액션이 `DEFEATED`로 바뀐 경우에만 재생한다. 피격 이펙트나 일반 경직으로 대신하지 않는다.

전투불능 4프레임은 다음 역할을 가진다.

1. 치명타를 받고 몸의 지지가 무너지는 자세
2. 다리와 몸통이 접히며 바닥으로 내려가는 자세
3. 바닥에 닿아 질량이 퍼지는 자세
4. 완전히 쓰러져 계속 유지되는 전투불능 자세

- 1~3프레임은 한 번만 재생하고 반복하지 않는다.
- 4프레임은 부활, 제거 또는 전투 종료까지 계속 유지한다.
- 기본 표시 시간은 `0.60초`이며 정규화 진행률 `0.00`, `0.20`, `0.45`, `0.72`에서 각 프레임으로 전환한다.
- 최종 프레임이 흐려지거나 사라지게 만들지 않는다. 소멸은 별도의 게임 규칙과 이펙트가 있을 때만 처리한다.
- 피, 절단과 과도한 신체 훼손 없이 실루엣과 낮아진 질량 중심으로 상태를 읽게 한다.
- 쓰러지는 동안 논리 앵커 `(256px, 416px)`는 이동하지 않는다. 이미지 안에서 몸체가 아래로 내려가야 한다.
- 누운 몸체와 긴 팔다리도 셀의 X/Y `32~480px` 안전 영역을 넘지 않는다.
- 좌우 반전했을 때도 쓰러지는 방향과 바닥 접점이 어색하지 않은 중립 조명을 사용한다.

## 9. 피격 표현

일반 몬스터의 피격은 기본적으로 별도의 피격 애니메이션 행을 추가하지 않고 프레젠테이션 이펙트 조합으로 표현한다. 작은 화면에 많은 적이 등장하는 전투에서는 이 방식이 읽기 쉽고 자산 비용도 낮다.

권장 피격 표현은 다음과 같다.

- 0.06~0.10초 동안 흰색 또는 밝은 적색으로 스프라이트를 플래시한다.
- 타격 위치에 짧은 스파크, 파편 또는 피격 입자를 표시한다.
- 공격 반대 방향으로 2~4px의 시각적 넉백을 적용한 뒤 빠르게 원위치시킨다.
- 강한 공격에는 아주 짧은 스쿼시 또는 화면 흔들림을 선택적으로 적용한다.
- 피격 이펙트가 선택 외곽선을 가리거나 선택 상태의 색을 바꾸지 않게 한다.
- 시각적 넉백은 렌더링 오프셋으로만 처리하고 도메인의 경로 진행도나 실제 위치를 변경하지 않는다.

Thornback Crawler는 `hit_progress`가 1에서 0으로 줄어드는 0.18초 동안 밝은 적색 플래시, 최대 4px의 반동, 타격 방향에 생기는 결정론적 파편을 함께 표시한다. 같은 개체 ID는 항상 같은 파편 각도를 사용하며, 실제 체력과 맵 좌표는 이 값으로 변경하지 않는다.

다음 경우에는 별도의 피격 애니메이션을 추가할 수 있다.

- 보스나 대형 몬스터처럼 한 개체를 오래 관찰하는 경우
- 경직, 방어 파괴 또는 쓰러짐이 실제 게임 상태인 경우
- 공격이 적의 행동을 취소했다는 사실을 명확하게 보여줘야 하는 경우

즉시 사망하는 일반 적은 피격 행 대신 피격 플래시 후 사망·소멸 이펙트로 연결한다.

## 10. 선택 및 대상 외곽선

선택 상태는 프레젠테이션 전용 상태로 관리한다.

```gdscript
enum HighlightState {
	NONE,
	HOVERED,
	SELECTED,
	ATTACK_TARGET,
}
```

| 상태 | 색상 |
| --- | --- |
| 선택 | `#FFD166` |
| 마우스 호버 | `#F4F7FF` |
| 공격 대상 | `#FF4D5A` |

- 약 3px 두께를 기준으로 한다.
- 사각형 프레임이 아니라 실제 알파 실루엣의 바깥쪽을 따라간다.
- 대기, 이동, 공격, 피격과 좌우 반전 중에도 외곽선이 정확히 유지돼야 한다.
- 아틀라스의 이웃 프레임이 샘플링되지 않도록 현재 프레임 영역을 제한한다.
- 선택, 호버 또는 공격 대상으로 표시되는 개체에만 활성화한다.
- 선택 상태를 도메인 엔티티나 전투 규칙에 추가하지 않는다.

## 11. 이미지 생성 프롬프트 템플릿

새 몬스터를 생성할 때 아래 프롬프트를 복사하고 대괄호 부분을 변경한다.

```text
Use case: stylized-concept
Asset type: production-ready 2D game sprite sheet
Primary request: Create an ORIGINAL [monster concept] for a dark fantasy horde action game.
Subject: [body shape], [limbs or attack organs], [unique silhouette feature], [eye or weak-point design].
Style/medium: hand-painted raster sprite, very dark body colors, nearly black rough outline, restrained upper-plane highlights, one bright focal accent.
Composition/framing: top-down three-quarter view facing toward the lower-right, strong readability at 48-64 pixel display size.
Layout: exactly 4 equal columns by 4 equal rows, sixteen frames total, on a 2048×2048 canvas. Every cell is exactly 512×512. Row 0 is a subtle seamless four-frame idle cycle. Row 1 is a seamless four-frame walk cycle. Row 2 is anticipation, windup, strike, and recovery. Row 3 is loss of support, collapse, ground impact, and an enduring defeated pose.
Constraints: uniform cell size; identical logical anchor at (256, 416), scale, camera angle, anatomy, palette, and lighting in every frame; keep every visible and semi-transparent pixel at least 32 pixels from every cell edge; transparent background; no grid lines; no labels; no text; no numbers; no UI; no extra objects; no cropped limbs; no watermark.
Avoid: copying an existing commercial monster design, rendered checkerboard backgrounds, inconsistent anatomy, changing camera angles, frame-to-frame scale changes.
Constraint supplement: use one identical ground-contact foot baseline in every frame and animation row; keep at least 16 transparent pixels between every visible or semi-transparent pixel and each cell boundary.
Avoid supplement: visible pixels touching cell boundaries, isolated black pixels, dark generation artifacts near frame edges, or motion trails crossing into neighboring cells.
```

배경이 체크무늬 또는 단색 RGB로 생성됐다면 다음과 같이 한 번만 보정한다.

```text
Use case: background-extraction
Asset type: production 2D game sprite sheet
Input images: Image 1 is the exact sprite sheet edit target.
Primary request: remove only the background and replace it with genuine full transparency outside the sprites and their intended contact shadows.
Constraints: preserve the exact layout, canvas proportions, frame order, anatomy, pose, scale, anchors, colors, lighting, outlines, motion streaks, and shadows. Do not redraw, restyle, crop, resize, shift, add, or remove monster details. Output must contain a real alpha channel, not a checkerboard rendered into RGB.
```

한 번의 보정에서는 한 종류의 변경만 요청한다. 배경 제거와 형태 수정처럼 서로 다른 작업을 동시에 요청하지 않는다.

## 12. 이미지 검증

- PNG가 32비트 RGBA 또는 동등한 알파 형식인가?
- 이미지 모서리 픽셀의 알파가 0인가?
- 시트 크기가 프레임 열과 행으로 정확하게 나누어지는가?
- 열여섯 프레임 모두 같은 몬스터로 보이는가?
- 눈, 팔다리 수, 등딱지와 공격 기관이 프레임마다 유지되는가?
- 실제 표시 크기에서 실루엣과 얼굴이 읽히는가?
- 대기, 이동, 공격, 전투불능 프레임의 역할이 구분되는가?
- 팔다리 또는 공격 잔상이 잘리지 않았는가?
- 대기, 이동과 공격 행의 발 기준선이 같은 화면 위치에 놓이는가?
- 비투명 픽셀이 셀 경계에 닿지 않고 안전한 투명 여백이 남아 있는가?
- 셀 경계에 고립된 검은 픽셀이나 반투명 생성 잔여물이 없는가?
- 오른쪽 진행과 좌우 반전된 왼쪽 진행에서 모두 이웃 프레임 유입이 없는가?

최종 이미지 생성 결과는 기본 생성 폴더에만 두지 말고 반드시 프로젝트의 `assets/` 아래로 복사한다. 기존 자산을 덮어쓸 때는 명시적인 교체 요청이 없으면 버전이 붙은 새 파일을 만든다.

## 13. Godot 구현 규칙

- 몬스터 이미지 렌더링과 강조 표시는 `features/battle/presentation/` 아래에 둔다.
- 기존 이동, 경로 선택, 공격, 피해 계산은 도메인 시뮬레이션을 그대로 사용한다.
- 프레젠테이션 코드가 도메인 규칙을 중복 계산하지 않게 한다.
- 아틀라스의 행과 열을 상수로 관리한다.
- 행별 발 기준선과 source 안전 여백을 자산별 상수 또는 읽기 전용 정의로 관리한다.
- 안전 여백을 제외해도 destination scale과 공통 발 앵커가 변하지 않도록 보정한다.
- 여러 개체가 같은 텍스처 자원을 공유하도록 한다.
- 선택 외곽선과 애니메이션 상태는 프레젠테이션 전용 typed state 또는 enum으로 관리한다.
- 피격 플래시, 입자와 시각적 넉백도 프레젠테이션 상태로 관리하고 실제 도메인 위치를 변경하지 않는다.
- 새로운 공개 계약이나 런타임 상태에 untyped `Dictionary`를 사용하지 않는다.
- 새 플레이어 표시 문자열이 필요하면 localization key를 만들고 영어와 한국어 항목을 모두 추가한다.

## 14. 실행 및 회귀 검증

1. Godot 4.7.1 에디터 헤드리스 실행으로 에셋을 임포트한다.
2. 새 GDScript와 씬에 파싱 오류가 없는지 확인한다.
3. 대기, 이동과 공격을 각각 한 사이클 이상 실행하고 전투불능은 한 번 재생한 뒤 마지막 프레임이 유지되는지 확인한다.
4. 일반 개체와 선택된 개체를 동시에 표시해 외곽선 색을 확인한다.
5. 대기, 이동, 공격, 피격과 좌우 반전 중 외곽선이 유지되는지 확인한다.
6. 피격 플래시와 시각적 넉백이 도메인 위치를 바꾸지 않는지 확인한다.
7. 기존 `tests/smoke_test.gd`를 실행한다.
8. 표시 문자열을 변경했다면 `tests/i18n_test.gd`도 실행한다.
9. 가능하면 GIF 또는 스크린샷을 만들어 결과를 시각적으로 확인한다.
10. 오른쪽 공격과 좌우 반전된 왼쪽 공격을 확대 캡처해 상태 전환 시 발 위치, 검은 경계 잔상과 인접 프레임 유입을 확인한다.

## 15. 현재 참고 구현

- 스프라이트 시트: `assets/battle/enemies/thornback_crawler/thornback_crawler_sheet.png`
- 이동·공격 GIF: `assets/battle/enemies/thornback_crawler/thornback_crawler_preview.gif`
- 스프라이트 렌더러: `features/battle/presentation/visuals/thornback_crawler_sprite_renderer.gd`
- 독립 데모 로직: `features/battle/presentation/demos/thornback_crawler_demo.gd`
- 독립 데모 씬: `scenes/thornback_crawler_demo.tscn`
- GIF 생성 도구: `tools/render_thornback_crawler_gif.py`

현재 Thornback Crawler 시트는 4×2 이전 규격이다. 최종 전투 적용 전 별도의 제자리 대기 행과 전투불능 행을 추가하고 각 셀을 512×512로 확장해 4×4 규격으로 이전해야 한다.

현재 렌더러에는 이동·공격 행의 60px 발 기준선 차이와 셀 경계의 검은 픽셀 유입을 막는 source 안전 여백 보정이 적용돼 있다. 4×3 시트로 확장할 때 이 보정 계약을 유지하고 새 대기 행의 발 기준선을 별도로 측정한다.

## 16. 다른 작업 세션에 전달할 요청문

```text
docs/MONSTER_ASSET_GUIDE.md를 먼저 읽고 그 지침을 따라 작업해줘.

기존 Thornback Crawler 구현을 참고해 새로운 몬스터의 4×4 대기·이동·공격·전투불능 스프라이트를 만들고, 실제 던전 맵 경로를 이동하는 독립 테스트 씬을 구현해줘. 방에 머무는 동안에는 대기 애니메이션, 공격 시에는 공격 애니메이션을 재생하고, HP가 0일 때만 전투불능을 한 번 재생한 뒤 마지막 프레임을 유지해줘. 피격은 우선 플래시, 입자와 시각적 넉백으로 표현하고 도메인 위치는 변경하지 마. 선택, 호버 또는 공격 대상 상태에는 가이드의 알파 실루엣 외곽선을 적용해줘. 기존 전투 도메인 규칙과 main.tscn은 변경하지 말고, Godot 4.7.1 파싱, 대기·이동·공격·전투불능 실행, 스모크 테스트, GIF 또는 스크린샷까지 검증해줘. 관련 없는 작업 트리 변경은 건드리지 마.
추가로 세 행의 발 기준선을 측정해 상태 전환 시 같은 화면 위치에 오도록 맞추고, source 안전 여백과 UV 클리핑을 적용해 오른쪽 공격과 좌우 반전 공격 모두에서 인접 프레임이나 검은 경계 픽셀이 유입되지 않게 해줘.
```
