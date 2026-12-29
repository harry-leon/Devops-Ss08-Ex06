# Bài 6: Xây dựng luồng CI/CD hoàn chỉnh (Multi-stage + GHCR)

- **Môn học:** Linux / DevOps
- **Dịch vụ mục tiêu:** `delivery-service` (Java 17 HTTP Microservice)
- **Môi trường thực nghiệm:** GitHub Actions (`ubuntu-latest`), Docker Engine, GitHub Container Registry (`ghcr.io`)

---

## 1. Phân tích yêu cầu đề bài

### 1.1 Mục tiêu cốt lõi (Objective)
- Tự chủ thiết kế và triển khai quy trình CI/CD End-to-End cho microservice `delivery-service`.
- Tối ưu hóa kích thước Docker image bằng kiến trúc **Multi-stage Build** (tách biệt stage biên dịch JDK và stage thực thi JRE).
- Tích hợp xác thực an toàn với **GitHub Container Registry (GHCR)** thông qua `GITHUB_TOKEN` mặc định.
- Tự động hóa kiểm thử vòng đời container (Verify Run) ngay trong pipeline.

### 1.2 Công cụ & Runtime bắt buộc
- **Java 17 (`eclipse-temurin:17-jdk-alpine` & `17-jre-alpine`)**: Biên dịch và chạy ứng dụng.
- **Docker**: Đóng gói image và chạy container kiểm thử.
- **GitHub Actions**: Nền tảng tự động hóa CI/CD (`.github/workflows/main.yml`).
- **GHCR (`ghcr.io`)**: Kho lưu trữ Docker image tích hợp sẵn trên GitHub.

### 1.3 Ràng buộc kỹ thuật & Bảo mật
- **Least Privilege (Nguyên tắc đặc quyền tối thiểu):**
  - Trong `Dockerfile`, tạo system user không có quyền root (`appuser:appgroup`) để chạy ứng dụng.
  - Trong `main.yml`, cấp quyền tối thiểu `permissions: contents: read, packages: write` cho `GITHUB_TOKEN`.
- **Chuẩn đặt tên image:** Tên repository phải được chuyển sang chữ thường (`lowercase`) theo chuẩn OCI/Docker khi gắn tag `ghcr.io/<owner>/<repo>:<tag>`.

---

## 2. Cấu trúc thư mục dự án

```text
.
├── .github/
│   └── workflows/
│       └── main.yml        # Luồng CI/CD tự động Build, Push GHCR & Verify Run
├── src/
│   └── main/java/com/example/delivery/
│       └── Main.java       # Mã nguồn Java HTTP server (/health endpoint)
├── Dockerfile              # Multi-stage build (JDK -> JRE, non-root user)
└── README.md               # Tài liệu báo cáo thực hành
```

---

## 3. Giải thích kỹ thuật

### 3.1 Multi-stage Dockerfile
- **Stage 1 (`builder`):** Sử dụng `eclipse-temurin:17-jdk-alpine` để biên dịch `Main.java` thành file `app.jar`.
- **Stage 2 (`runtime`):** Sử dụng `eclipse-temurin:17-jre-alpine` (nhẹ hơn nhiều so với JDK), chỉ sao chép `app.jar` từ stage `builder`, thiết lập `appuser` và khởi chạy bằng `ENTRYPOINT ["java", "-jar", "/app/app.jar"]`.

### 3.2 Luồng CI/CD (`.github/workflows/main.yml`)
Pipeline chạy tuần tự trong 1 job `build-and-verify`:
1. **Checkout:** Tải mã nguồn về runner.
2. **Prepare metadata:** Chuẩn hóa tên repository về chữ thường và tạo tag theo `github.sha` và `latest`.
3. **Build Docker image:** Biên dịch image từ `Dockerfile`.
4. **Login GHCR:** Đăng nhập `ghcr.io` bằng `docker/login-action@v3` với `secrets.GITHUB_TOKEN`.
5. **Push image:** Đẩy cả 2 tag (`<sha>` và `latest`) lên GHCR.
6. **Verify run:** Khởi chạy container nền (`docker run -d`), kiểm tra trạng thái (`docker ps`), xem log (`docker logs`), gọi `curl -fsS http://localhost:8080/health` và dọn dẹp container.

---

## 4. Kết quả kiểm thử (Verification)

Khi push code lên nhánh `master`, GitHub Actions tự động kích hoạt workflow `CI/CD Pipeline - delivery-service`:
- Image được đẩy thành công lên `ghcr.io/harry-leon/devops-ss08-ex06`.
- Bước `Verify run` xác nhận container ở trạng thái `Up`, log in ra `delivery-service started on port 8080`, và `/health` trả về `{"status":"UP","service":"delivery-service"}`.

![GitHub Actions Verify](actions_verify.png)
