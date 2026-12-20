<?php
declare(strict_types=1);
require __DIR__ . '/db.php';
session_start();

if ($_SERVER['REQUEST_METHOD'] !== 'POST') { header('Location: /'); exit; }

$u = (string)($_POST['username'] ?? '');
$p = (string)($_POST['password'] ?? '');
try {
    // Aplicatia nu vede tabela users: verificarea se face in DB (functie SECURITY DEFINER).
    $st = db()->prepare('SELECT id, username, role FROM check_login(:u, :p)');
    $st->execute([':u' => $u, ':p' => $p]);
    $row = $st->fetch(PDO::FETCH_ASSOC);
} catch (Throwable $e) {
    error_log('db error: ' . $e->getMessage());
    $row = false;
}
if ($row) {
    session_regenerate_id(true);
    $_SESSION['uid']  = (int)$row['id'];
    $_SESSION['user'] = $row['username'];
    $_SESSION['role'] = $row['role'];
    header('Location: /');
} else {
    error_log('login esuat pentru utilizatorul: ' . substr($u, 0, 64));
    header('Location: /?fail=1');
}
