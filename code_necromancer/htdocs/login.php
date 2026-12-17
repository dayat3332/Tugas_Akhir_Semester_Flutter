<?php
header('Content-Type: application/json; charset=UTF-8');
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Headers: *');
header('Access-Control-Allow-Methods: POST, OPTIONS');

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    http_response_code(200);
    exit;
}

// Konfigurasi koneksi ke MySQL (Docker env atau fallback XAMPP lokal)
$host   = getenv('DB_HOST') ?: 'db';
$db     = getenv('DB_NAME') ?: 'db_code_necromancer';
$dbUser = getenv('DB_USER') ?: 'root';
$dbPass = getenv('DB_PASS') !== false ? getenv('DB_PASS') : 'rootpassword';

// Coba beberapa kandidat host agar jalan di Docker maupun XAMPP lokal
$hostsToTry = [$host, 'db', '127.0.0.1', 'localhost'];
$conn = null;
foreach ($hostsToTry as $h) {
    if (!$h) continue;
    $tmp = @new mysqli($h, $dbUser, $dbPass, $db);
    if (!$tmp->connect_error) {
        $conn = $tmp;
        break;
    }
}

if (!$conn || $conn->connect_error) {
    http_response_code(500);
    echo json_encode(['status' => 'error', 'message' => 'Koneksi database gagal']);
    exit;
}

// =========================================================================
// MODE 1: Google Sign-In dengan Verifikasi ID Token (Modul 14 hal. 13-14)
// =========================================================================
$idToken = $_POST['id_token'] ?? '';
if (!empty($idToken)) {
    // Verifikasi ID Token langsung ke server Google
    $url = 'https://oauth2.googleapis.com/tokeninfo?id_token=' . urlencode($idToken);
    $context = stream_context_create(['http' => ['ignore_errors' => true]]);
    $response = @file_get_contents($url, false, $context);
    $userData = json_decode($response ?: '{}', true);

    if (!is_array($userData) || isset($userData['error']) || empty($userData['email'])) {
        http_response_code(401);
        echo json_encode(['status' => 'error', 'message' => 'Token tidak valid!']);
        exit;
    }

    $email = $conn->real_escape_string($userData['email']);
    $nama  = $conn->real_escape_string($userData['name'] ?? explode('@', $userData['email'])[0]);

    // Cek apakah user sudah pernah terdaftar di tabel users
    $cekUser = $conn->query("SELECT id FROM users WHERE email = '$email'");
    if ($cekUser && $cekUser->num_rows == 0) {
        $conn->query("INSERT INTO users (nama, email) VALUES ('$nama', '$email')");
        $pesan = 'Akun baru berhasil didaftarkan di CodeNecromancer!';
    } else {
        $pesan = 'Selamat datang kembali!';
    }

    echo json_encode([
        'status'  => 'success',
        'message' => $pesan,
        'user'    => ['nama' => $nama, 'email' => $email],
    ]);
    exit;
}

// =========================================================================
// MODE 2: Login Manual Email & Password (tetap dipertahankan)
// =========================================================================
$email    = trim($_POST['email'] ?? '');
$password = $_POST['password'] ?? '';

if ($email === '' || $password === '') {
    http_response_code(400);
    echo json_encode(['status' => 'error', 'message' => 'Token kosong atau email/password wajib diisi!']);
    exit;
}

$stmt = $conn->prepare('SELECT id, nama, email, password_hash FROM users WHERE email = ? LIMIT 1');
$stmt->bind_param('s', $email);
$stmt->execute();
$res  = $stmt->get_result();
$user = $res ? $res->fetch_assoc() : null;

if (!$user || empty($user['password_hash']) || !password_verify($password, $user['password_hash'])) {
    http_response_code(401);
    echo json_encode(['status' => 'error', 'message' => 'Email atau password salah']);
    exit;
}

echo json_encode([
    'status' => 'success',
    'user'   => [
        'id'    => $user['id'],
        'nama'  => $user['nama'],
        'email' => $user['email'],
    ],
]);
