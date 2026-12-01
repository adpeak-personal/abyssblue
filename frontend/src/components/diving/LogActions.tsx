"use client";

import { useEffect, useRef, useState } from "react";
import Link from "next/link";
import { useRouter } from "next/navigation";
import { MoreHorizontal, Pencil, Trash2 } from "lucide-react";
import { ApiError, apiFetch } from "@/lib/api";

/**
 * 로그 더보기 메뉴 — 수정 / 삭제.
 *
 * 내 로그북에서만 쓰므로 권한은 서버가 다시 확인한다.
 */
export function LogActions({ logId, diveNo }: { logId: number; diveNo: number }) {
  const router = useRouter();
  const [open, setOpen] = useState(false);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const boxRef = useRef<HTMLDivElement>(null);

  useEffect(() => {
    if (!open) return;
    const onDown = (e: MouseEvent) => {
      if (!boxRef.current?.contains(e.target as Node)) setOpen(false);
    };
    document.addEventListener("mousedown", onDown);
    return () => document.removeEventListener("mousedown", onDown);
  }, [open]);

  const onDelete = async () => {
    // 로그는 되살릴 수 없다 — 글과 달리 휴지통이 없다
    if (!confirm(`${diveNo}번째 다이빙 기록을 지울까요? 되돌릴 수 없어요.`)) return;

    setBusy(true);
    setError(null);
    try {
      await apiFetch<void>(`/logs/${logId}`, { method: "DELETE" });
      setOpen(false);
      router.refresh();
    } catch (err) {
      setError(err instanceof ApiError ? err.message : "로그를 지우지 못했어요.");
      setOpen(false);
    } finally {
      setBusy(false);
    }
  };

  return (
    <div ref={boxRef} className="relative shrink-0">
      <button
        type="button"
        aria-label={`${diveNo}번째 다이빙 더보기`}
        onClick={() => setOpen((v) => !v)}
        className="rounded-lg p-1.5 text-gray-400 hover:bg-gray-100 hover:text-gray-600"
      >
        <MoreHorizontal size={18} />
      </button>

      {open && (
        <div className="absolute right-0 top-9 z-10 w-32 overflow-hidden rounded-lg border border-gray-200 bg-white py-1 shadow-lg">
          <Link
            href={`/logbook/${logId}/edit`}
            className="flex items-center gap-2 px-3 py-2 text-sm text-gray-700 hover:bg-gray-50"
          >
            <Pencil size={14} /> 수정
          </Link>
          <button
            type="button"
            onClick={() => void onDelete()}
            disabled={busy}
            className="flex w-full items-center gap-2 px-3 py-2 text-sm text-coral-600 hover:bg-coral-50 disabled:opacity-50"
          >
            <Trash2 size={14} /> {busy ? "지우는 중…" : "삭제"}
          </button>
        </div>
      )}

      {error && (
        <p className="absolute right-0 top-9 z-10 w-48 rounded-lg bg-coral-50 px-3 py-2 text-xs text-coral-700 shadow">
          {error}
        </p>
      )}
    </div>
  );
}
