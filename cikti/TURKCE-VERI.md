# Türkçe veri dosyaları

`araclar/turkce_veri_coz.py orijinal cikti` ile üretilir. Dosya biçimlerinin açıklaması betiğin başında.

## turkce-ingilizce.tsv (23.994 başlık)
`başlık <TAB> karşılıklar <TAB> alanlar`
- `|` karşılık ayracı, başındaki `•` yeni numaralı anlam (ingilizce-turkce.tsv ile aynı kural)
- Alan (Hekimlik, Müzik...) çoğunda boş. Orijinal pencerede gösterilip gösterilmediği bilinmiyor, şimdilik gösterme.
- Başlık çok sözcüklü olabilir: "okul kaçağı", "okuldan kaçmak"

## es-anlamlilar.tsv (13.801 başlık + 5.531 yönlendirme)
`başlık <TAB> grup <TAB> sözcükler`
- Bir başlığın her grubu ayrı satırdadır: 1.Anlam, 2.Anlam, Mecaz, Argo, Renk, Türemiş, Bitkibilim...
- Grup `bkz` ise üçüncü sütundaki sözcüğün kaydına git (okul -> mektep)
- "1.Anlam", "Türemiş" ve uzmanlık alanlarının yeri doğrulandı. Mecaz / Argo / Renk ayrımı ile "Mecaz 2", "Argo 2" örneklerden çıkarılan yorumdur.

## turkce-sozcukler.txt (22.962 sözcük)
Programın Türkçe sözcük listesi; Adam Asma için kullanılabilir. Fiil kökleri ve bazı ekli biçimler de içindedir, oyunda kullanmadan süz.

## Doğrulama (referans/ ekran görüntüleri)
- "okul": okul, okul kaçağı, okuldan kaçmak, okulu asmak; okul = school
- "öz": 1.Anlam, 2.Anlam, 3.Anlam, Türemiş; Türemiş = özalgı, özbağışık, özbeöz, özbeslenme, özdenetim, özdenge...

## Bilinen eksikler
- cesaret, güvenoy ve sağlam kayıtlarının sonu okunamadı, listeleri eksik veya hatalı olabilir.
- 50 `bkz` yönlendirmesinin hedefi yok.
- MTU.SOZ (kullanıcı sözlüğü, 2.193 kayıt) kısmen okunuyor, dışa aktarılmadı. Yazım denetimi kuralları (sözcük sınıfları) çözülmedi.
