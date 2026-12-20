<?php
declare(strict_types=1);
require __DIR__ . '/db.php';
session_start();

$q = trim((string)($_GET['q'] ?? ''));
$rows = [];
$err = null;
try {
    // Interogare parametrizata: textul cautat nu poate deveni SQL.
    $st = db()->prepare('SELECT name, price FROM products WHERE name ILIKE :q ORDER BY name LIMIT 50');
    $st->execute([':q' => '%' . $q . '%']);
    $rows = $st->fetchAll(PDO::FETCH_ASSOC);
} catch (Throwable $e) {
    error_log('db error: ' . $e->getMessage());
    $err = 'Serviciu indisponibil.';
}

// Contul bancar al utilizatorului autentificat (date mascate, venite din functiile DB).
$account = null;
$tx = [];
if (!empty($_SESSION['uid'])) {
    try {
        $st = db()->prepare('SELECT * FROM my_account(:uid)');
        $st->execute([':uid' => (int)$_SESSION['uid']]);
        $account = $st->fetch(PDO::FETCH_ASSOC) ?: null;

        $st = db()->prepare('SELECT * FROM my_transactions(:uid)');
        $st->execute([':uid' => (int)$_SESSION['uid']]);
        $tx = $st->fetchAll(PDO::FETCH_ASSOC);
    } catch (Throwable $e) {
        error_log('db error: ' . $e->getMessage());
        $err = 'Serviciu indisponibil.';
    }
}
?>
<!doctype html>
<html lang="ro"><head><meta charset="utf-8"><title>Magazin telefoane</title><link rel="stylesheet" href="/style.css"></head>
<body>
<h1>Magazin telefoane</h1>
<?php if (!empty($_SESSION['user'])): ?>
  <p>Autentificat ca <b><?= h($_SESSION['user']) ?></b> (<?= h($_SESSION['role']) ?>) – <a href="/logout.php">iesire</a></p>
  <?php if ($account): ?>
  <h2>Contul meu</h2>
  <table>
    <tr><th>IBAN</th><td><?= h($account['iban_masked']) ?></td></tr>
    <tr><th>Sold</th><td><?= h($account['balance']) ?> RON</td></tr>
    <tr><th>Card</th><td><?= h($account['card_masked']) ?> (exp. <?= h($account['card_exp']) ?>)</td></tr>
  </table>
  <h3>Ultimele tranzactii</h3>
  <table>
    <tr><th>Data</th><th>Descriere</th><th>Suma</th></tr>
    <?php foreach ($tx as $t): ?>
    <tr><td><?= h(substr((string)$t['ts'], 0, 16)) ?></td><td><?= h($t['description']) ?></td><td><?= h($t['amount']) ?></td></tr>
    <?php endforeach; ?>
  </table>
  <h2>Produse</h2>
  <?php endif; ?>
<?php else: ?>
  <form method="post" action="/login.php">
    <input name="username" placeholder="utilizator" required>
    <input name="password" type="password" placeholder="parola" required>
    <button>Autentificare</button>
  </form>
  <?php if (isset($_GET['fail'])): ?><p class="err">Autentificare esuata.</p><?php endif; ?>
<?php endif; ?>

<form method="get"><input name="q" value="<?= h($q) ?>" placeholder="cauta produs"><button>Cauta</button></form>
<?php if ($err): ?><p class="err"><?= h($err) ?></p><?php endif; ?>
<table>
<tr><th>Produs</th><th>Pret</th></tr>
<?php foreach ($rows as $r): ?>
<tr><td><?= h($r['name']) ?></td><td><?= h($r['price']) ?></td></tr>
<?php endforeach; ?>
</table>
</body></html>
