# GDD CHI TIẾT — Game 14: Tiny Planet Terraformer

## 1. Tóm tắt
- **Thể loại:** Cozy spherical sandbox + automation, 1–4 người/server (mỗi người 1 hành tinh), ghé thăm xã hội.
- **Cảm xúc chính:** "hành tinh nhỏ của riêng mình" — đi bộ vòng quanh nó trong 10 giây, nhìn nó xanh dần lên.
- **Phiên chơi mục tiêu:** người mới đạt 100% sau ~2–3 phút đào tay + di chuyển; sau đó là skin, nâng cấp, thành tựu, nhiệm vụ ngày và xã hội.

## 2. Vòng lặp
1. **Đào** `[E]` trên hành tinh của mình: +3 quặng/lần (khoan +1/cấp), hồi 0.9s; lần thứ 8 có +1 Tinh Thể.
2. **Xây** `[B]` vào 12 ô (đỉnh khối 20 mặt đều, cách nhau ≥ 23 stud). Ô kế tiếp sáng xanh.
3. **Địa hoá** = trung bình 4 chỉ số (mỗi chỉ số tối đa 100).
4. **Bán** `[R]` 10 quặng ở Trạm Chợ → Credits → nâng cấp, skin.
5. **Bay** `[1–4]` tới nhà / Trạm Chợ / Solaria-7 / hành tinh bạn bè.

## 3. Công trình
| Công trình | Quặng | Tinh Thể | O₂ | Nước | Cây | Điện | Ghi chú |
|---|---|---|---|---|---|---|---|
| Pin Mặt Trời | 30 | 0 | 0 | 0 | 0 | 30 | xây được ngay với 40 quặng ban đầu |
| Trạm Nước | 40 | 0 | 8 | 30 | 6 | 0 | |
| Vòm Sinh Thái | 55 | 2 | 26 | 8 | 30 | 0 | |
| Drone Đào Quặng | 60 | 0 | 0 | 0 | 0 | 10 | +2 quặng / 2s (chậm hơn đào tay) |
| Đèn Giao Thương | 90 | 4 | 0 | 0 | 0 | 10 | bán từ xa, +2 Cr/lô, +4 Cr / 2s |

- Kế hoạch mẫu đạt 100% với 10 ô: 3 Pin + 1 Đèn + 3 Trạm Nước + 3 Vòm. Test duyệt mọi tổ hợp ≤ 12 ô: đạt được, và **không loại nào spam một mình đạt 100%**.
- Tái chế công trình cuối: hoàn 50% (làm tròn xuống) → luôn lỗ, không farm được.
- GamePass VIP: −20% quặng khi xây (tái chế vẫn lỗ).

## 4. Thế giới
- 4 tiểu hành tinh bán kính 22 (khí quyển ×1.22), Trạm Chợ ở giữa (sàn Ø48), Solaria-7 (bán kính 18, đã sống 100%).
- Trọng lực hướng tâm trong vùng 34 stud trên mặt đất; ngoài vùng là trọng lực thường (rơi khỏi vũ trụ → tia kéo về nhà).
- Tàu con thoi: spline Catmull-Rom khép kín 12 điểm, vòng 70s, cách mọi khí quyển ≥ 16 stud.

## 5. Sự kiện & xã hội
- **100% Địa hoá:** toast toàn server, mưa 10 sao băng, vòng cực quang quay; sau đó cứ 14s mưa 3 sao băng.
- **Like:** đứng gần hành tinh bạn (≤ 60 stud trên mặt đất) → thả ♥: người thả +5 Cr, chủ hành tinh +25 Cr; 1 lần/người/ngày UTC.
- **Ghé thăm:** tính 1 lần/nơi/ngày cho nhiệm vụ & thành tựu (Solaria-7 cũng tính).
- **Bảng Xếp Hạng 3D:** 5 hành tinh xanh nhất server (% rồi ♥), làm mới mỗi 3s.

## 6. Tiến trình
- Nâng cấp (Credits): Khoan Laser (+1 quặng/cấp), Tăng Tốc Drone (+25%/cấp), Vòng Giao Thương Cực Quang (+10% giá bán/cấp), Động Cơ Bước Nhảy (Solaria hồi nhanh hơn 6s, +2 quặng thưởng).
- Skin: Băng Giá 900 · Pha Lê 1600 · Hoàng Kim 2600 · Ngân Hà 3600 (hoặc miễn phí khi có thành tựu "Hành Tinh Sống").
- 8 thành tựu (BadgeService khi điền `badgeId`), 4 nhiệm vụ ngày, quà 7 ngày, mã quà `PLANET14` (+250), `TERRAFORM` (+300), `DEVORBIT` (+400).

## 7. Kiếm tiền (F2P, không pay-to-win bắt buộc)
- GamePass: VIP Kiến Trúc Sư (149 R$), x2 Quặng & Credits (199 R$), Gói Bầu Trời Cực Quang (99 R$, vòng cực quang từ 50%).
- DevProduct: +600 Cr (49), +2.500 Cr (149), +100 Quặng (39).
