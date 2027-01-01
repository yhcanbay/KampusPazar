-- Queensguard'ı açar: ekranı olan ilk sürümle birlikte uygulanır. Bulmacaları
-- bu andan sonraki isteklerle çekilir.

update public.games set is_active = true where code = 'queensguard';
