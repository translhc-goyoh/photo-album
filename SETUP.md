# 가족 사진첩 설정 안내

사진첩 페이지는 GitHub Pages에 올라가 있고, 사진·로그인·가족 명단은 Supabase에 저장됩니다.
아래 순서대로 한 번만 설정하면 됩니다.

## 1. Supabase 프로젝트 만들기

1. https://supabase.com 에 가입하고 **New project** 를 누릅니다.
2. 이름은 자유(예: `family-album`), 지역은 **Northeast Asia (Seoul)** 을 고릅니다.
3. 데이터베이스 비밀번호는 안전한 곳에 적어 둡니다. (사진첩에서는 쓰지 않습니다)

## 2. 표와 보안 규칙 만들기

1. 왼쪽 메뉴 **SQL Editor** → **New query**
2. 이 폴더의 `supabase/setup.sql` 내용을 전부 붙여 넣고 **Run**
3. "Success" 가 나오면 끝입니다. (여러 번 실행해도 괜찮습니다)

## 3. 아무나 가입하지 못하게 막기 (중요)

**Authentication → Sign In / Providers** 에서

- **Allow new users to sign up** 을 **끕니다**.
- Email 공급자는 켜 둔 채로 둡니다.

이걸 끄지 않으면, 가족 이메일을 아는 누군가가 그 이메일로 먼저 가입해서 사진을 볼 수 있습니다.

## 4. 가족 계정 만들기

가족 한 명마다:

1. **Authentication → Users → Add user → Create new user**
2. 이메일과 처음 비밀번호를 적고 **Auto Confirm User** 를 켠 채로 만듭니다.
3. **SQL Editor** 에서 가족 명단에 넣습니다. (이메일은 소문자로)

```sql
insert into public.family_members (email, display_name) values
  ('me@example.com',  '나'),
  ('mom@example.com', '엄마');
```

`display_name` 은 사진첩에 "엄마님", "엄마 님이 올림" 처럼 보이는 이름입니다.
가족에게 이메일과 처음 비밀번호를 알려 주고, 로그인한 뒤 **비밀번호 변경** 으로 바꾸게 해 주세요.

가족을 빼려면:

```sql
delete from public.family_members where email = 'mom@example.com';
```

(계정까지 지우려면 Authentication → Users 에서 삭제. 이때 그 사람이 올린 사진 목록도 함께 지워집니다.)

## 5. 사진첩에 연결하기

1. **Project Settings → API Keys** (또는 **Data API**) 에서
   - **Project URL** (예: `https://abcd1234.supabase.co`)
   - **publishable key** (`sb_publishable_...`, 없으면 `anon` `public` 키)
   를 복사합니다.
2. `config.js` 의 `SUPABASE_URL`, `SUPABASE_KEY` 에 붙여 넣습니다.
3. **secret 키나 service_role 키는 절대 넣지 마세요.** 넣으면 누구나 모든 사진을 지울 수 있게 됩니다.

## 알아 두면 좋은 것

- 사진은 올릴 때 긴 변 2048px 큰 사진과 640px 작은 사진으로 줄여서 저장합니다.
  무료 플랜 저장 공간(1GB)에 사진 수백~천여 장이 들어갑니다.
- 무료 플랜 프로젝트는 일주일 넘게 아무도 접속하지 않으면 일시 정지될 수 있습니다.
  그럴 땐 Supabase 대시보드에서 **Restore** 를 누르면 다시 켜집니다.
- 사진 제목·앨범·날짜는 올린 뒤에 고칠 수 없습니다. 지우고 다시 올려 주세요.

## 앨범

- 가족 누구나 탭 끝의 **앨범 추가** 버튼으로 앨범을 만들 수 있습니다. (최대 50개, 이름 20자)
- 사진이 하나도 없는 앨범은 **만든 사람만** 지울 수 있습니다. (빈 앨범을 열면 "이 빈 앨범 지우기" 버튼이 보입니다)
- 처음 앨범(여행·일상·계절)은 웹에서 지울 수 없습니다.
- 관리자가 앨범 이름을 바꾸거나 지우려면 SQL Editor 에서:

```sql
-- 이름 바꾸기 (그 앨범의 사진도 함께 옮겨짐)
update public.albums set name = '가족 여행' where name = '여행';

-- 지우기 (사진이 남아 있으면 지워지지 않음)
delete from public.albums where name = '계절';
```

## setup.sql 을 다시 실행해야 할 때

`setup.sql` 이 바뀌면 SQL Editor 에서 전체를 다시 실행하면 됩니다.
이미 있는 표·사진·가족 명단은 지워지지 않고, 바뀐 부분만 적용됩니다.
