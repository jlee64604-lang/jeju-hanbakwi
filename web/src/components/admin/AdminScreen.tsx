"use client";

// 이 파일이 하는 일: 관리자 화면 조립. 로그인 · 관리자 여부를 확인한 뒤 "사용자" / "여행지" / "AI 명령" / "AI 사용량" 탭을 보여 줍니다.
// 화면에서 막는 것은 안내일 뿐이고, 진짜로 막는 일은 서버가 합니다(관리자가 아니면 /admin 주소가 403).
// 데이터는 hooks/useAdminUsers.ts · useAdminSpots.ts, 표와 폼은 components/admin/ 에 있습니다.
import { Suspense, useState } from "react";
import Link from "next/link";
import { useSearchParams } from "next/navigation";
import { ShieldAlert } from "lucide-react";
import { useAuth } from "@/components/AuthProvider";
import { LoginPanel } from "@/components/LoginPanel";
import { MoreButton } from "@/components/MoreButton";
import { SearchBar } from "@/components/SearchBar";
import { UsageView } from "@/components/UsageView";
import { Empty, ErrorBox, Loading } from "@/components/States";
import { AdminHome } from "@/components/admin/AdminHome";
import { AdminSpotTable } from "@/components/admin/AdminSpotTable";
import { AiCommandPanel } from "@/components/admin/AiCommandPanel";
import { AdminUserTable } from "@/components/admin/AdminUserTable";
import { AdminArchiveTable } from "@/components/admin/AdminArchiveTable";
import { ArchiveItemForm } from "@/components/admin/ArchiveItemForm";
import { AdminDialectTable } from "@/components/admin/AdminDialectTable";
import { DialectForm } from "@/components/admin/DialectForm";
import { AdminBreweryCourseList } from "@/components/admin/AdminBreweryCourseList";
import { BreweryCourseForm } from "@/components/admin/BreweryCourseForm";
import { SpotForm } from "@/components/admin/SpotForm";
import { btnPrimary, chip } from "@/components/ui";
import { useAdminSpots, type HiddenFilter } from "@/hooks/useAdminSpots";
import { useAdminArchive, type ArchiveHiddenFilter } from "@/hooks/useAdminArchive";
import { useAdminDialect, type DialectHiddenFilter } from "@/hooks/useAdminDialect";
import { useAdminBreweryCourse } from "@/hooks/useAdminBreweryCourse";
import { useAdminUsers } from "@/hooks/useAdminUsers";
import { useAsync } from "@/hooks/useAsync";
import { TAMRA_ADMIN } from "@/lib/brand";
import { searchAdminDialect } from "@/lib/adminDialect";
import { parseSpotGap, type SpotGap } from "@/lib/adminSummary";
import { adminSections, archiveEntry, searchAdminArchive, searchArchive } from "@/lib/adminArchive";
import { getAdminArchive, getMeta } from "@/lib/api";
import type { AdminArchiveItem, AdminBreweryCourse, AdminDialectItem, AdminSpot } from "@/lib/types";

export default function AdminScreen() {
  return <Suspense fallback={<Loading />}><AdminEntry /></Suspense>;
}

function AdminEntry() {
  const title = TAMRA_ADMIN.title;
  const entry = archiveEntry(useSearchParams().get("tab"));
  const { loading, token, me, meLoading, meError, reloadMe } = useAuth();

  if (loading || meLoading) return <Loading />;

  if (!token) {
    return (
      <Notice title={title} text="운영자로 등록된 Google 계정으로 로그인해 주세요.">
        <LoginPanel next={entry.next} />
      </Notice>
    );
  }
  // 로그인은 했는데 /me 를 못 받았으면(서버가 꺼짐 등) 관리자인지 알 수 없으므로 다시 시도를 보여 줍니다.
  if (!me) return <ErrorBox message={meError ?? "내 정보를 불러오지 못했어요."} onRetry={reloadMe} />;
  if (!me.is_admin) return <Notice title={title} text="관리자만 볼 수 있는 화면입니다." />;

  return <AdminContent tab={entry.tab} token={token} myId={me.id} />;
}

function Notice({ title, text, children }: { title: string; text: string; children?: React.ReactNode }) {
  return (
    <div className="mx-auto max-w-md space-y-4 py-10 text-center">
      <ShieldAlert size={32} className="mx-auto text-primary" aria-hidden="true" />
      <h1 className="text-2xl font-extrabold">{title}</h1>
      <p className="text-muted">{text}</p>
      {children && <div className="flex justify-center">{children}</div>}
    </div>
  );
}

function AdminContent({ token, myId, tab }: { token: string; myId: string; tab: ReturnType<typeof archiveEntry>["tab"] }) {
  return (
    <div className="space-y-5">
      <h1 className="text-2xl font-extrabold"><Link href={TAMRA_ADMIN.path}>TAMRA 통합 관리</Link></h1>
      <nav className="grid gap-3 sm:grid-cols-2" aria-label="관리자 메뉴">
        {adminSections.map(section => (
          <Link key={section.id} href={`${TAMRA_ADMIN.path}?tab=${section.id}`}
            aria-current={tab === section.id ? "page" : undefined}
            className="rounded-card border border-line bg-surface p-4 hover:border-primary aria-[current=page]:border-primary">
            <strong>{section.label}</strong>
            <span className="block text-sm text-muted">{section.detail}</span>
          </Link>
        ))}
      </nav>
      {/* 탭을 열 때만 데이터를 불러오도록 탭마다 작은 함수로 나눴습니다. */}
      {tab === "home" ? (
        <AdminHome token={token} />
      ) : tab === "users" ? (
        <UsersTab token={token} myId={myId} />
      ) : tab === "spots" ? (
        <SpotsTab token={token} />
      ) : tab === "ai" ? (
        <AiCommandPanel token={token} />
      ) : tab === "archive" ? (
        <ArchiveTab token={token} />
      ) : tab === "breweries" ? (
        <BreweryCourseTab token={token} />
      ) : tab === "dialect" ? (
        <DialectTab token={token} />
      ) : (
        <section aria-label="AI 사용량">
          <UsageView scope="admin" token={token} />
        </section>
      )}
    </div>
  );
}

// ---------------------------------------------------------------- 사용자 탭

function UsersTab({ token, myId }: { token: string; myId: string }) {
  const [q, setQ] = useState("");
  const users = useAdminUsers(token, q);
  const list = users.list;

  return (
    <section className="space-y-4" aria-label="사용자">
      <SearchBar initial={q} onSearch={setQ} placeholder="이메일 일부로 찾기" label="사용자 이메일 검색" />
      {list === null ? (
        <Loading />
      ) : list.error && list.items.length === 0 ? (
        <ErrorBox message={list.error} onRetry={users.reload} />
      ) : list.items.length === 0 ? (
        <Empty title="조건에 맞는 사용자가 없어요" hint={q ? "검색어를 바꿔 보세요." : undefined} />
      ) : (
        <>
          {users.actionError && (
            <p role="alert" className="text-sm text-primary">
              {users.actionError}
            </p>
          )}
          <AdminUserTable users={list.items} myId={myId} busyId={users.busyId} onSuspend={users.setSuspended} />
          {list.error && <ErrorBox message={list.error} />}
          <MoreButton hasMore={users.hasMore} busy={users.moreBusy} onMore={users.loadMore} />
        </>
      )}
    </section>
  );
}

// ---------------------------------------------------------------- 여행지 탭

const HIDDEN_OPTIONS: { label: string; value: HiddenFilter }[] = [
  { label: "전체", value: "" },
  { label: "보이는 곳", value: "false" },
  { label: "숨긴 곳", value: "true" },
];

const GAP_OPTIONS: { label: string; value: SpotGap }[] = [
  { label: "정보 전체", value: "" },
  { label: "사진 없음", value: "photo" },
  { label: "좌표 없음", value: "coords" },
];

function SpotsTab({ token }: { token: string }) {
  const [q, setQ] = useState("");
  const [hidden, setHidden] = useState<HiddenFilter>("");
  // 빠진 정보 보기(첫 화면 요약에서 ?tab=spots&gap=photo 로 들어오면 처음부터 켜짐)
  const gapParam = useSearchParams().get("gap");
  const [gap, setGap] = useState<SpotGap>(() => parseSpotGap(gapParam));
  // 폼: null = 닫힘, "new" = 추가, AdminSpot = 그 여행지 수정
  const [editing, setEditing] = useState<AdminSpot | "new" | null>(null);
  const spots = useAdminSpots(token, q, hidden, gap);
  const meta = useAsync(getMeta); // 분류·지역·테마 선택지
  const list = spots.list;

  return (
    <section className="space-y-4" aria-label="여행지">
      <SearchBar initial={q} onSearch={setQ} placeholder="여행지 이름으로 찾기" label="여행지 이름 검색" />

      <div className="flex flex-wrap items-center gap-2">
        <div className="flex gap-2" role="group" aria-label="보기">
          {HIDDEN_OPTIONS.map((option) => (
            <button
              key={option.label}
              type="button"
              aria-pressed={hidden === option.value}
              onClick={() => setHidden(option.value)}
              className={chip(hidden === option.value)}
            >
              {option.label}
            </button>
          ))}
        </div>
        <div className="flex gap-2" role="group" aria-label="빠진 정보">
          {GAP_OPTIONS.map((option) => (
            <button key={option.label} type="button" aria-pressed={gap === option.value} onClick={() => setGap(option.value)} className={chip(gap === option.value)}>
              {option.label}
            </button>
          ))}
        </div>
        {/* 선택지(/meta)를 받아야 폼을 그릴 수 있어서, 받기 전에는 누를 수 없게 합니다. */}
        <button type="button" disabled={!meta.data} onClick={() => setEditing("new")} className={`${btnPrimary} ml-auto`}>
          여행지 추가
        </button>
      </div>
      {meta.error && <ErrorBox message={`선택지를 불러오지 못해 추가·수정을 할 수 없어요. (${meta.error})`} onRetry={meta.reload} />}

      {list === null ? (
        <Loading />
      ) : list.error && list.items.length === 0 ? (
        <ErrorBox message={list.error} onRetry={spots.reload} />
      ) : list.items.length === 0 ? (
        <Empty title="조건에 맞는 여행지가 없어요" hint="검색어나 보기 필터를 바꿔 보세요." />
      ) : (
        <>
          {/* total 은 첫 묶음에서만 오므로 useCursorList 가 기억해 둔 값입니다 */}
          {list.total !== null && <p className="text-sm text-muted">전체 {list.total}곳 · {list.items.length}곳을 보여 드려요</p>}
          {spots.actionError && (
            <p role="alert" className="text-sm text-primary">
              {spots.actionError}
            </p>
          )}
          <AdminSpotTable
            spots={list.items}
            busyId={spots.busyId}
            onEdit={(spot) => setEditing(spot)}
            onSetHidden={spots.setHidden}
          />
          {list.error && <ErrorBox message={list.error} />}
          <MoreButton hasMore={spots.hasMore} busy={spots.moreBusy} onMore={spots.loadMore} />
        </>
      )}

      {editing !== null && meta.data && (
        <SpotForm
          // key: 다른 여행지를 열면 폼의 입력값을 새로 채웁니다.
          key={editing === "new" ? "new" : editing.id}
          meta={meta.data}
          spot={editing === "new" ? null : editing}
          onSubmit={(values) => spots.saveSpot(editing === "new" ? null : editing, values)}
          onClose={() => setEditing(null)}
        />
      )}
    </section>
  );
}

const ARCHIVE_HIDDEN_OPTIONS: { label: string; value: ArchiveHiddenFilter }[] = [
  { label: "전체", value: "" }, { label: "공개", value: "false" }, { label: "숨김", value: "true" },
];

function BreweryCourseTab({ token }: { token: string }) {
  const [editing, setEditing] = useState<AdminBreweryCourse | null>(null);
  const breweries = useAdminBreweryCourse(token);
  if (breweries.loading) return <Loading />;
  if (breweries.error && breweries.items.length === 0) return <ErrorBox message={breweries.error} onRetry={breweries.reload} />;
  return (
    <section className="space-y-4" aria-label="양조장 코스 숫자 칸 관리">
      <p className="text-sm text-muted">양조장 하루 코스를 짤 때 쓰는 숫자 칸(운영 요일 · 시간, 투어 요일 · 시각, 근처 장소의 거리 · 시간 · 휴무)을 고칠 수 있어요. 고친 값은 서버 자료 파일 위에 얹히고, ‘원본으로 되돌리기’로 언제든 파일 값으로 돌아갑니다. 소개 · 투어 설명 · 출처는 여기서 고치지 않습니다.</p>
      {breweries.actionError && <p role="alert" className="text-sm text-primary">{breweries.actionError}</p>}
      {breweries.error && <ErrorBox message={breweries.error} onRetry={breweries.reload} />}
      <p role="status" className="text-sm text-muted">양조장 {breweries.total}곳 · 고쳐 쓰는 곳 {breweries.items.filter((i) => i.edited).length}곳</p>
      <AdminBreweryCourseList items={breweries.items} busyId={breweries.busyId} onEdit={setEditing} onReset={breweries.reset} />
      {editing !== null && <BreweryCourseForm key={editing.brewery_id} item={editing} onSubmit={(body) => breweries.save(editing, body)} onClose={() => setEditing(null)} />}
    </section>
  );
}

function DialectTab({ token }: { token: string }) {
  const [query, setQuery] = useState("");
  const [hidden, setHidden] = useState<DialectHiddenFilter>("");
  const [editing, setEditing] = useState<AdminDialectItem | null | "new">(null);
  const dialect = useAdminDialect(token, hidden);
  if (dialect.loading) return <Loading />;
  if (dialect.error && dialect.items.length === 0) return <ErrorBox message={dialect.error} onRetry={dialect.reload} />;
  const items = searchAdminDialect(dialect.items, query);
  return (
    <section className="space-y-4" aria-label="제주어 사전 관리">
      <p className="text-sm text-muted">제주어 낱말을 추가하고 고칠 수 있어요. 출처가 1개 이상 있어야 저장되고, ‘출처를 열어 확인했어요’를 체크해야 공개 사전에 나옵니다. 낱말을 지우는 기능은 없고 숨기기만 됩니다. 공개된 낱말은 번역기(AI)의 근거로도 쓰여요.</p>
      <div className="flex flex-wrap items-center gap-3">
        <SearchBar label="제주어 검색" placeholder="낱말, 표준어, 분류 또는 ID 검색" onSearch={setQuery} />
        <div className="flex gap-2" role="group" aria-label="공개 상태">
          {ARCHIVE_HIDDEN_OPTIONS.map((option) => <button key={option.label} type="button" aria-pressed={hidden === option.value}
            onClick={() => setHidden(option.value)} className={chip(hidden === option.value)}>{option.label}</button>)}
        </div>
        <button type="button" onClick={() => setEditing("new")} className={`${btnPrimary} ml-auto`}>낱말 추가</button>
      </div>
      {dialect.actionError && <p role="alert" className="text-sm text-primary">{dialect.actionError}</p>}
      {dialect.error && <ErrorBox message={dialect.error} onRetry={dialect.reload} />}
      <p role="status" className="text-sm text-muted">전체 {dialect.total}건 · 검색 결과 {items.length}건</p>
      {items.length === 0 ? <Empty title="조건에 맞는 낱말이 없어요" hint="검색어를 바꾸거나 새 낱말을 추가해 보세요." /> : (
        <AdminDialectTable items={items} busyId={dialect.busyId} onEdit={setEditing} onChange={dialect.change} />
      )}
      {editing !== null && <DialectForm item={editing === "new" ? null : editing} onSubmit={(body) => dialect.save(editing === "new" ? null : editing, body)} onClose={() => setEditing(null)} />}
    </section>
  );
}

function ArchiveTab({ token }: { token: string }) {
  const [query, setQuery] = useState("");
  const [catalogQuery, setCatalogQuery] = useState("");
  const [hidden, setHidden] = useState<ArchiveHiddenFilter>("");
  const [editing, setEditing] = useState<AdminArchiveItem | null | "new">(null);
  const archive = useAdminArchive(token, hidden);
  const catalog = useAsync(getAdminArchive);
  if (archive.loading) return <Loading />;
  if (archive.error && archive.items.length === 0) return <ErrorBox message={archive.error} onRetry={archive.reload} />;
  const items = searchAdminArchive(archive.items, query);
  const catalogRows = searchArchive(catalog.data ?? [], catalogQuery);
  return (
    <section className="space-y-4" aria-label="탐라 가이드 관리">
      <p className="text-sm text-muted">신화·전통주·향토음식·장소 자료를 추가하고 고칠 수 있어요. 관광지는 ‘여행지’ 탭에서 관리합니다.</p>
      <div className="flex flex-wrap items-center gap-3">
        <SearchBar label="가이드 검색" placeholder="이름, 소개, 분류 또는 ID 검색" onSearch={setQuery} />
        <div className="flex gap-2" role="group" aria-label="공개 상태">
          {ARCHIVE_HIDDEN_OPTIONS.map((option) => <button key={option.label} type="button" aria-pressed={hidden === option.value}
            onClick={() => setHidden(option.value)} className={chip(hidden === option.value)}>{option.label}</button>)}
        </div>
        <button type="button" onClick={() => setEditing("new")} className={`${btnPrimary} ml-auto`}>가이드 항목 추가</button>
      </div>
      {archive.actionError && <p role="alert" className="text-sm text-primary">{archive.actionError}</p>}
      {archive.error && <ErrorBox message={archive.error} onRetry={archive.reload} />}
      <p role="status" className="text-sm text-muted">전체 {archive.total}건 · 검색 결과 {items.length}건</p>
      {items.length === 0 ? <Empty title="조건에 맞는 가이드 항목이 없어요" hint="검색어를 바꾸거나 새 항목을 추가해 보세요." /> : (
        <AdminArchiveTable items={items} busyId={archive.busyId} onEdit={setEditing} onSetHidden={archive.setHidden} />
      )}
      {editing !== null && <ArchiveItemForm item={editing === "new" ? null : editing} onSubmit={(body) => archive.save(editing === "new" ? null : editing, body)} onClose={() => setEditing(null)} />}

      <section className="space-y-4 border-t border-line pt-5" aria-label="공개 가이드 전체 보기">
        <div>
          <h2 className="text-lg font-bold">공개 가이드 전체 보기</h2>
          <p className="text-sm text-muted">여행지와 양조장을 포함한 공개 자료예요. 여행지는 ‘여행지’ 탭, 양조장 자료는 서버 자료 파일에서 관리합니다.</p>
        </div>
        <SearchBar label="공개 가이드 검색" placeholder="이름, 분류, 양조장 지역 또는 ID 검색" onSearch={setCatalogQuery} />
        {catalog.loading ? <Loading /> : catalog.error ? <ErrorBox message={catalog.error} onRetry={catalog.reload} /> : (
          <>
            <p role="status" className="text-sm text-muted">공개 자료 {catalogRows.length}건</p>
            {catalogRows.length === 0 ? <Empty title="조건에 맞는 공개 자료가 없어요" /> : (
              <ul className="grid gap-3 sm:grid-cols-2">
                {catalogRows.map((row) => <li key={`${row.category}-${row.id}`} className="min-w-0 rounded-card border border-line bg-surface p-4">
                  <strong className="break-words">{row.name}</strong> · {row.category}
                  <p className="break-words text-sm text-muted">{row.detail}</p>
                  <small>{row.id}</small>
                </li>)}
              </ul>
            )}
          </>
        )}
      </section>
    </section>
  );
}
