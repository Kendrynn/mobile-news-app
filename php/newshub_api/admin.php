<?php

if ($action === 'stats' && $method === 'GET') {
    requireRole($db, 'admin');
    $data = [];
    foreach (['articles', 'categories', 'comments', 'reactions'] as $table) {
        $data[$table] = (int)query($db, 'SELECT COUNT(*) FROM ' . $table)->fetchColumn();
    }
    $data['members'] = (int)query($db, "SELECT COUNT(*) FROM users WHERE role = 'member'")->fetchColumn();
    reply(200, ['data' => $data]);
}

if ($action === 'moderation' && $method === 'GET') {
    requireRole($db, 'admin');
    $rows = query(
        $db,
        'SELECT m.*, u.name, a.title
         FROM comments m
         JOIN users u ON u.id = m.user_id
         JOIN articles a ON a.id = m.article_id
         ORDER BY m.id DESC'
    )->fetchAll();
    reply(200, ['data' => $rows]);
}

if ($action === 'members') {
    requireRole($db, 'admin');

    if ($method === 'GET') {
        $rows = query(
            $db,
            "SELECT id, name, email, created_at FROM users WHERE role = 'member' ORDER BY id DESC"
        )->fetchAll();
        reply(200, ['data' => $rows]);
    }

    if ($method === 'DELETE') {
        $stmt = query($db, "DELETE FROM users WHERE id = ? AND role = 'member'", [$id]);
        if (!$stmt->rowCount()) {
            reply(404, ['message' => 'Member tidak ditemukan']);
        }
        reply(200, ['message' => 'Member dihapus']);
    }
}
