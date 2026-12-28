% =====================================================================
% prolog_kb.pl - KNOWLEDGE BASE TUGAS BESAR EAS
% Topik : Penataan Zona Pedagang Sate Keliling di Kawasan Malioboro
% Isu   : Asap pembakaran sate mengganggu kenyamanan wisatawan dan
%         aktivitas toko di kawasan Malioboro.
% Isi   : 9 predikat fakta, 15 Facts, 8 Rules, 1 rantai 3 langkah.
%
% Konvensi penulisan:
%   - Nama predikat dan konstanta: huruf kecil, kata dipisah "_".
%   - Variabel: huruf kapital (X, Y, Z, R, M, N, L, A).
%   - Semua Rule memakai variabel, sehingga saat query dijalankan
%     terjadi proses unifikasi (variabel diikat ke konstanta).
%   - Variabel anonim "_" dipakai untuk bagian yang tidak dibutuhkan.
%   - Data bertanda [SIMULASI] belum tersedia pada data tugas besar.
%   - Jarak dan radius bertanda [YAML] diambil dari file graf
%     case_20_asap_sate.yaml (bobot edge dalam meter).
% =====================================================================


% =====================================================================
% BAGIAN 1 - FACTS (15 FACTS)
% Argumen pertama pada hampir semua fakta adalah titik/lokasi pada
% graf, sehingga KB ini terhubung dengan model graf tugas besar.
% =====================================================================

% ---------------------------------------------------------------------
% 1.1 Facts berbasis predikat n-ary (6 Facts)
% ---------------------------------------------------------------------

% prosedur_zona(Lokasi, Status): status prosedur penempatan zona.
% Akar masalah: prosedur penempatan pedagang berdasarkan zona belum ada.
prosedur_zona(jl_tilarso, belum_ada).
prosedur_zona(jl_mojar, belum_ada).

% lapak_dekat(Lapak, Objek): lapak berada dekat suatu objek.
% Akar masalah: pedagang berjualan terlalu dekat dengan toko.
lapak_dekat(teras_malioboro_1, toko).

% arah_angin(Lokasi, Sasaran): ke mana angin membawa asap dari lokasi.
% Akar masalah: arah angin membawa asap menuju pengunjung atau toko.
arah_angin(jl_tilarso, menuju_pengunjung).
arah_angin(jl_mojar, menuju_toko).

% informasi_sebaran_asap(Lokasi, Status): ketersediaan informasi sebaran.
% Akar masalah: informasi tingkat penyebaran asap belum tersedia.
informasi_sebaran_asap(jl_pabringan, belum_ada).

% ---------------------------------------------------------------------
% 1.2 Facts dengan struktur / functor (9 Facts)
% Functor (meter/1, radius/1, pengunjung/1, ...) membungkus nilai
% kuantitatif agar dapat dibaca dan dibandingkan secara numerik.
% ---------------------------------------------------------------------

% jarak_titik(Asal, Tujuan, meter(Jarak)): jarak langsung pada graf.
% Edge graf tidak berarah; arah argumen dibuat dari sumber asap
% (jl_tilarso) ke tetangganya agar mudah dibandingkan dengan radius.
jarak_titik(jl_tilarso, jl_mojar, meter(100)).                % [YAML]
jarak_titik(jl_tilarso, jl_limaran, meter(100)).              % [YAML]
jarak_titik(jl_tilarso, jl_mayor_suryotomo, meter(200)).      % [YAML]
jarak_titik(jl_tilarso, jl_panembahan_senopati, meter(210)).  % [YAML]
jarak_titik(jl_tilarso, jl_pabringan, meter(350)).            % [YAML]

% jarak_pejalan_kaki(Lapak, meter(Jarak)): jarak lapak ke pejalan kaki.
jarak_pejalan_kaki(teras_malioboro_1, meter(2)).              % [SIMULASI]

% jangkauan_asap(Sumber, radius(Meter)): radius sebaran asap sumber.
jangkauan_asap(jl_tilarso, radius(300)).                      % [YAML]

% kepadatan(Area, pengunjung(Jumlah), waktu(Waktu)): kepadatan area.
kepadatan(pasar_sore_malioboro, pengunjung(300), waktu(siang)). % [SIMULASI]

% data_pengunjung(Area, akurasi(Tingkat), pembaruan(Frekuensi)):
% kualitas data pengunjung. Akar masalah: data kurang akurat.
data_pengunjung(pasar_sore_malioboro, akurasi(rendah), pembaruan(bulanan)). % [SIMULASI]


% =====================================================================
% BAGIAN 2 - RULES (8 RULES)
% Setiap rule ditulis dengan notasi FOL pada komentarnya.
% Tanda ":-" dibaca "jika", tanda koma dibaca "dan" (konjungsi).
% =====================================================================

% ---------------------------------------------------------------------
% R1 - Deteksi risiko benturan (sebab: titik berada dalam radius asap)
% FOL: forall X,Y,R,M [ (JangkauanAsap(X,radius(R)) ^
%                         JarakTitik(X,Y,meter(M)) ^ M <= R)
%                         -> BerisikoBentrok(X,Y) ]
% Arti: Y berisiko bentrok dengan X bila jaraknya tidak melebihi
%       radius asap X. Dua titik yang saling terkena asap tidak boleh
%       berjualan pada slot yang sama (dasar pewarnaan graf).
% ---------------------------------------------------------------------
berisiko_bentrok(X, Y) :-
    jangkauan_asap(X, radius(R)),
    jarak_titik(X, Y, meter(M)),
    M =< R.

% ---------------------------------------------------------------------
% R2 - Indikasi gangguan asap pada wisatawan
% FOL: forall X,Y,N,T [ (ArahAngin(X,menuju_pengunjung) ^
%                         Kepadatan(Y,pengunjung(N),waktu(T)) ^ N > 200)
%                         -> IndikasiGangguanAsapWisatawan(X,Y) ]
% Arti: bila angin dari X menuju pengunjung dan area Y padat (> 200
%       orang), wisatawan di Y berpotensi terganggu asap.
% Catatan: ini indikator awal, bukan bukti paparan asap aktual, karena
%       KB belum memiliki jarak spesifik antara X dan Y.
% ---------------------------------------------------------------------
indikasi_gangguan_asap_wisatawan(X, Y) :-
    arah_angin(X, menuju_pengunjung),
    kepadatan(Y, pengunjung(N), waktu(_)),
    N > 200.

% ---------------------------------------------------------------------
% R3 - Kebutuhan koordinasi zona
% FOL: forall X,Y,M [ (ProsedurZona(X,belum_ada) ^
%                       ProsedurZona(Y,belum_ada) ^
%                       JarakTitik(X,Y,meter(M)) ^ X != Y)
%                       -> PerluKoordinasiZona(X,Y) ]
% Arti: dua lokasi berbeda yang bertetangga langsung dan sama-sama
%       belum punya prosedur zona perlu dikoordinasikan.
% ---------------------------------------------------------------------
perlu_koordinasi_zona(X, Y) :-
    prosedur_zona(X, belum_ada),
    prosedur_zona(Y, belum_ada),
    jarak_titik(X, Y, meter(_)),
    X \= Y.

% ---------------------------------------------------------------------
% R4 - Prioritas penataan (menggabungkan R1 dan R3)
% FOL: forall X,Y [ (BerisikoBentrok(X,Y) ^ PerluKoordinasiZona(X,Y))
%                    -> PrioritasPenataan(X,Y) ]
% Arti: pasangan lokasi menjadi prioritas bila risiko asapnya terbukti
%       DAN kebutuhan koordinasinya terbukti.
% ---------------------------------------------------------------------
prioritas_penataan(X, Y) :-
    berisiko_bentrok(X, Y),
    perlu_koordinasi_zona(X, Y).

% ---------------------------------------------------------------------
% R5 - Rekomendasi penataan (menggabungkan R4 dan R2)
% FOL: forall X,Y,Z [ (PrioritasPenataan(X,Y) ^
%                       IndikasiGangguanAsapWisatawan(X,Z))
%                       -> RekomendasiPenataan(X,Y,Z) ]
% Arti: bila pasangan X-Y prioritas dan asap dari X berpotensi
%       mengganggu wisatawan di Z, maka direkomendasikan penataan
%       zona untuk X-Y dengan perhatian khusus pada area Z.
% ---------------------------------------------------------------------
rekomendasi_penataan(X, Y, Z) :-
    prioritas_penataan(X, Y),
    indikasi_gangguan_asap_wisatawan(X, Z).

% ---------------------------------------------------------------------
% R6 - Lapak berisiko bagi pejalan kaki (sebab: lapak dekat toko dan
%      sangat dekat dengan pejalan kaki)
% FOL: forall L,D [ (LapakDekat(L,toko) ^ JarakPejalanKaki(L,meter(D))
%                     ^ D < 5) -> LapakBerisikoPejalanKaki(L) ]
% Arti: lapak yang menempel pada toko dan berjarak kurang dari 5 meter
%       dari pejalan kaki membuat asap langsung terhirup pejalan kaki.
% ---------------------------------------------------------------------
lapak_berisiko_pejalan_kaki(L) :-
    lapak_dekat(L, toko),
    jarak_pejalan_kaki(L, meter(D)),
    D < 5.

% ---------------------------------------------------------------------
% R7 - Perlu pembaruan data (sebab: data tidak akurat pada area padat)
% FOL: forall A,N,F [ (DataPengunjung(A,akurasi(rendah),pembaruan(F)) ^
%                       Kepadatan(A,pengunjung(N),waktu(_)) ^ N > 200)
%                       -> PerluPembaruanData(A) ]
% Arti: area yang padat pengunjung tetapi datanya berakurasi rendah
%       harus didahulukan pembaruan datanya, sebab keputusan penataan
%       dibuat dari data tersebut.
% ---------------------------------------------------------------------
perlu_pembaruan_data(A) :-
    data_pengunjung(A, akurasi(rendah), pembaruan(_)),
    kepadatan(A, pengunjung(N), waktu(_)),
    N > 200.

% ---------------------------------------------------------------------
% R8 - Titik belum terpantau (pembanding R1: titik DI LUAR radius)
% FOL: forall X,Y,R,M [ (JangkauanAsap(X,radius(R)) ^
%                         JarakTitik(X,Y,meter(M)) ^ M > R ^
%                         InformasiSebaranAsap(Y,belum_ada))
%                         -> TitikBelumTerpantau(X,Y) ]
% Arti: titik di luar radius asap yang diketahui tidak otomatis aman
%       bila informasi sebaran asapnya belum ada; titik itu perlu
%       dipantau.
% ---------------------------------------------------------------------
titik_belum_terpantau(X, Y) :-
    jangkauan_asap(X, radius(R)),
    jarak_titik(X, Y, meter(M)),
    M > R,
    informasi_sebaran_asap(Y, belum_ada).


% =====================================================================
% BAGIAN 3 - RANTAI INFERENSI 3 LANGKAH (P -> Q -> R -> S)
% P : fakta jangkauan_asap, jarak_titik, prosedur_zona, arah_angin,
%     kepadatan
% Q : berisiko_bentrok(X,Y) [R1], perlu_koordinasi_zona(X,Y) [R3],
%     indikasi_gangguan_asap_wisatawan(X,Z) [R2]
% R : prioritas_penataan(X,Y) [R4]
% S : rekomendasi_penataan(X,Y,Z) [R5]
% Query : ?- rekomendasi_penataan(X, Y, Z).
% Hasil : X = jl_tilarso, Y = jl_mojar, Z = pasar_sore_malioboro
% =====================================================================

% =====================================================================
% BAGIAN 4 - DELAPAN QUERY WAJIB UNTUK APLIKASI
%   1. ?- berisiko_bentrok(X, Y).                      (R1)
%   2. ?- indikasi_gangguan_asap_wisatawan(X, Y).      (R2)
%   3. ?- perlu_koordinasi_zona(X, Y).                 (R3)
%   4. ?- prioritas_penataan(X, Y).                    (R4)
%   5. ?- rekomendasi_penataan(X, Y, Z).               (R5, rantai 3)
%   6. ?- lapak_berisiko_pejalan_kaki(L).              (R6)
%   7. ?- perlu_pembaruan_data(A).                     (R7)
%   8. ?- titik_belum_terpantau(X, Y).                 (R8)
% =====================================================================