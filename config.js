/*
  ───────────── 사진첩 설정 ─────────────

  1. Supabase 대시보드 → Project Settings → API Keys(또는 Data API) 에서
     Project URL 과 publishable(anon) 키를 복사해 아래에 붙여 넣으세요.
     이 두 값은 웹페이지에 공개돼도 괜찮은 값입니다.
     (secret / service_role 키는 절대 여기에 넣지 마세요!)

  2. 앨범 이름을 바꾸거나 늘리고 싶으면 ALBUMS 를 고치세요.
*/

const SUPABASE_URL = "https://yuoxnhpnvewmieybslve.supabase.co";
const SUPABASE_KEY = "sb_publishable_Y_f4Vu51Bhjbhe6N2NV_IA_VCOGA7t_";

const ALBUMS = ["여행", "일상", "계절"];
