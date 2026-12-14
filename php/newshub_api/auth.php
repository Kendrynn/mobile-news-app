<?php

if ($action === 'register' && $method === 'POST') {
    $body = input();
    $name = field($body, 'name');
    $email = strtolower(field($body, 'email'));
    $password = is_string($body['password'] ?? null) ? $body['password'] : '';

    if (
        mb_strlen($name) < 2 ||
        mb_strlen($name) > 100 ||
        strlen($email) > 190 ||
        !filter_var($email, FILTER_VALIDATE_EMAIL) ||
        strlen($password) < 8 ||
        strlen($password) > 72
    ) {
        reply(422, ['message' => 'Nama 2–100 karakter, email valid, password 8–72 byte']);
    }

    try {
        query(
            $db,
            "INSERT INTO users (name, email, password_hash, role) VALUES (?, ?, ?, 'member')",
            [$name, $email, password_hash($password, PASSWORD_DEFAULT)]
        );
    } catch (PDOException $e) {
        if (($e->errorInfo[1] ?? 0) == 1062) {
            reply(409, ['message' => 'Email sudah terdaftar']);
        }
        throw $e;
    }

    reply(201, ['message' => 'Registrasi member berhasil']);
}

if ($action === 'login' && $method === 'POST') {
    $body = input();
    $password = is_string($body['password'] ?? null) ? $body['password'] : '';
    $user = query(
        $db,
        'SELECT id, name, email, password_hash, role FROM users WHERE email = ?',
        [strtolower(field($body, 'email'))]
    )->fetch();

    if (!$user || !password_verify($password, $user['password_hash'])) {
        reply(401, ['message' => 'Email atau password salah']);
    }

    query($db, 'DELETE FROM sessions WHERE expires_at <= NOW()');

    $token = bin2hex(random_bytes(32));
    query(
        $db,
        'INSERT INTO sessions (token_hash, user_id, expires_at) VALUES (?, ?, DATE_ADD(NOW(), INTERVAL 7 DAY))',
        [hash('sha256', $token), $user['id']]
    );

    unset($user['password_hash']);
    reply(200, ['token' => $token, 'user' => $user]);
}

if ($action === 'logout' && $method === 'POST') {
    currentUser($db);
    query(
        $db,
        'DELETE FROM sessions WHERE token_hash = ?',
        [hash('sha256', $_SERVER['HTTP_X_AUTH_TOKEN'])]
    );
    reply(200, ['message' => 'Logout berhasil']);
}

if ($action === 'profile' && $method === 'GET') {
    reply(200, ['data' => currentUser($db)]);
}

if ($action === 'profile' && $method === 'PUT') {
    $user = currentUser($db);
    $name = field(input(), 'name');
    if (mb_strlen($name) < 2 || mb_strlen($name) > 100) {
        reply(422, ['message' => 'Nama 2–100 karakter']);
    }
    query($db, 'UPDATE users SET name = ? WHERE id = ?', [$name, $user['id']]);
    $user['name'] = $name;
    reply(200, ['data' => $user]);
}

if ($action === 'password' && $method === 'PUT') {
    $user = currentUser($db);
    $body = input();
    $current = is_string($body['current_password'] ?? null) ? $body['current_password'] : '';
    $next = is_string($body['new_password'] ?? null) ? $body['new_password'] : '';

    if (strlen($next) < 8 || strlen($next) > 72) {
        reply(422, ['message' => 'Password baru harus 8–72 byte']);
    }

    $row = query($db, 'SELECT password_hash FROM users WHERE id = ?', [$user['id']])->fetch();
    if (!$row || !password_verify($current, $row['password_hash'])) {
        reply(401, ['message' => 'Password lama tidak sesuai']);
    }

    query(
        $db,
        'UPDATE users SET password_hash = ? WHERE id = ?',
        [password_hash($next, PASSWORD_DEFAULT), $user['id']]
    );

    $currentHash = hash('sha256', $_SERVER['HTTP_X_AUTH_TOKEN'] ?? '');
    query(
        $db,
        'DELETE FROM sessions WHERE user_id = ? AND token_hash <> ?',
        [$user['id'], $currentHash]
    );

    reply(200, ['message' => 'Password berhasil diperbarui']);
}
