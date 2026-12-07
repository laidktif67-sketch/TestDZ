import { profilesApi } from "../features/profiles/profiles-api";
import { identityApi } from "../shared/auth/identity-api";

export function translateAuthError(message: string) {
  const value = message.toLowerCase();
  if (value.includes("already registered") || value.includes("already been registered")) return "هذا البريد مسجل بالفعل. جرّب تسجيل الدخول.";
  if (value.includes("invalid login credentials")) return "البريد الإلكتروني أو كلمة المرور غير صحيحة.";
  if (value.includes("email not confirmed")) return "يجب تأكيد بريدك الإلكتروني قبل تسجيل الدخول.";
  if (value.includes("password") && value.includes("least")) return "كلمة المرور لا تستوفي الحد الأدنى المطلوب.";
  if (value.includes("too many requests") || value.includes("rate limit")) return "محاولات كثيرة خلال وقت قصير. انتظر قليلاً ثم أعد المحاولة.";
  return "تعذر إكمال العملية. تحقق من البيانات وحاول مرة أخرى.";
}

export async function getPostAuthRoute(
  userId: string,
  options: { requestDeveloperRole?: boolean } = {},
): Promise<"/tester-dashboard" | "/onboarding"> {
  if (options.requestDeveloperRole) {
    const { data, error } = await identityApi.getCurrentUser();
    if (error) throw error;

    // User metadata is used only to create a role request, never to authorize access.
    if (data.user?.id === userId && data.user.user_metadata?.account_type === "developer") {
      const roles = await identityApi.getUserRoles(userId);
      if (!roles.includes("developer")) {
        const { error: requestError } = await identityApi.requestDeveloperRole(
          "Developer access requested during account registration.",
        );
        if (requestError) throw requestError;
      }
    }
  }

  const { data: profile, error } = await profilesApi.getOnboardingStatus(userId);
  if (error) throw error;
  return profile?.onboarding_completed_at ? "/tester-dashboard" : "/onboarding";
}

/** Accept only same-app tester preview paths; never allow external or arbitrary redirects. */
export function getSafeAuthRedirect(value: string | null | undefined): string | null {
  if (!value) return null;
  const safeTestRoute = /^\/tests\/[A-Za-z0-9-]+(?:\?invite=[A-Za-z0-9_-]{43})?$/;
  return safeTestRoute.test(value) ? value : null;
}
