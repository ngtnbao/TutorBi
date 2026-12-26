const { supabaseUrl, publishableKey } = window.TUTORBI_CONFIG ?? {};
const apiRoot = supabaseUrl?.replace(/\/$/, "");
const sessionKey = "tutorbi-development-session";
let session = readSession();
let currentContext = null;

const el = (id) => document.getElementById(id);
const authView = el("auth-view");
const workspaceView = el("workspace-view");
const notice = el("notice");

function readSession() {
  try { return JSON.parse(sessionStorage.getItem(sessionKey) || "null"); }
  catch { return null; }
}

function saveSession(next) {
  session = next;
  if (next) sessionStorage.setItem(sessionKey, JSON.stringify(next));
  else sessionStorage.removeItem(sessionKey);
}

function showMessage(message, isError = false) {
  notice.textContent = message;
  notice.classList.toggle("error", isError);
  notice.hidden = false;
}

function clearMessage() { notice.hidden = true; }

async function request(path, { method = "GET", body, auth = true, retry = true, extraHeaders = {} } = {}) {
  if (!apiRoot || !publishableKey) throw new Error("The Supabase app settings are missing.");
  const headers = { apikey: publishableKey, "Content-Type": "application/json", ...extraHeaders };
  if (auth && session?.access_token) headers.Authorization = `Bearer ${session.access_token}`;
  const response = await fetch(`${apiRoot}${path}`, {
    method,
    headers,
    ...(body === undefined ? {} : { body: JSON.stringify(body) }),
  });
  if (response.status === 401 && auth && retry && session?.refresh_token) {
    await refreshSession();
    return request(path, { method, body, auth, retry: false, extraHeaders });
  }
  const payload = response.status === 204 ? null : await response.json().catch(() => null);
  if (!response.ok) {
    if (response.status === 401 && auth) saveSession(null);
    const message = payload?.msg || payload?.message || payload?.error_description || payload?.error || "Request failed. Please try again.";
    throw new Error(message);
  }
  return payload;
}

async function refreshSession() {
  const refreshed = await request(`/auth/v1/token?grant_type=refresh_token`, {
    method: "POST", auth: false, retry: false,
    body: { refresh_token: session.refresh_token },
  });
  saveSession(refreshed);
}

function setPasswordMode(active) {
  el("signin-form").hidden = active;
  el("password-form").hidden = !active;
  el("forgot-button").hidden = active;
  el("auth-title").textContent = active ? "Finish account setup" : "Welcome back";
  el("auth-copy").textContent = active
    ? "Choose a password to finish setting up your account."
    : "Sign in with the email address your tutor invited.";
}

function takeAuthTokensFromUrl() {
  const params = new URLSearchParams(location.hash.slice(1));
  const accessToken = params.get("access_token");
  const refreshToken = params.get("refresh_token");
  if (accessToken && refreshToken) {
    saveSession({ access_token: accessToken, refresh_token: refreshToken, token_type: "bearer" });
    history.replaceState(null, "", `${location.pathname}${location.search}`);
    return true;
  }
  return false;
}

function bandOptions(select, value, optional = false) {
  select.replaceChildren();
  if (optional) select.add(new Option("Not set", ""));
  for (let band = 0; band <= 9; band += 0.5) {
    const option = new Option(band.toFixed(1).replace(".0", ""), String(band));
    if (String(value ?? "") === String(band)) option.selected = true;
    select.add(option);
  }
}

function targetPayload(form) {
  const data = new FormData(form);
  const numberOrNull = (key) => data.get(key) === "" ? null : Number(data.get(key));
  return {
    target_overall: numberOrNull("target_overall"),
    target_reading: numberOrNull("target_reading"),
    target_listening: numberOrNull("target_listening"),
    target_writing: numberOrNull("target_writing"),
    target_speaking: numberOrNull("target_speaking"),
  };
}

function showSignedOut() {
  authView.hidden = false;
  workspaceView.hidden = true;
}

async function loadWorkspace() {
  authView.hidden = true;
  workspaceView.hidden = false;
  el("students-list").replaceChildren();
  const memberships = await request("/rest/v1/current_workspace_context?select=workspace_id,role");
  if (!memberships?.length) {
    el("workspace-title").textContent = "Account setup is not finished";
    el("workspace-copy").textContent = "This account does not have an active Tutor Bi workspace role yet. Ask the tutor to finish the one-time account setup.";
    el("invite-panel").hidden = true;
    el("list-title").textContent = "No workspace access";
    return;
  }
  currentContext = memberships[0];
  const isTutor = currentContext.role === "tutor";
  el("workspace-title").textContent = isTutor ? "Tutor workspace" : "Your learning space";
  el("workspace-copy").textContent = isTutor
    ? "Invite students and manage the targets they see in their learning space."
    : "Your current targets are set by your tutor.";
  el("invite-panel").hidden = !isTutor;
  el("list-eyebrow").textContent = isTutor ? "STUDENTS" : "YOUR PROFILE";
  el("list-title").textContent = isTutor ? "Student targets" : "Your targets";

  const query = new URLSearchParams({
    select: "user_id,email,full_name,starting_overall,target_overall,target_reading,target_listening,target_writing,target_speaking",
    workspace_id: `eq.${currentContext.workspace_id}`,
    order: "full_name.asc",
  });
  const students = await request(`/rest/v1/student_profiles?${query}`);
  el("students-list").replaceChildren();
  for (const student of students) renderStudent(student, isTutor);
  if (!students.length) {
    const empty = document.createElement("p");
    empty.className = "muted";
    empty.textContent = isTutor ? "No students have been invited yet." : "Your profile is not ready yet. Ask your tutor for help.";
    el("students-list").append(empty);
  }
}

function renderStudent(student, isTutor) {
  const card = el("student-template").content.firstElementChild.cloneNode(true);
  card.querySelector(".student-name").textContent = student.full_name;
  card.querySelector(".student-email").textContent = student.email;
  card.querySelector(".student-role").textContent = isTutor ? "Student" : "Student profile";
  const form = card.querySelector(".targets-form");
  if (!isTutor) {
    card.querySelector(".student-role").hidden = true;
    card.querySelector(".student-email").hidden = true;
    card.querySelector(".save-targets").hidden = true;
    for (const field of form.elements) if (field.tagName === "SELECT") field.disabled = true;
  }
  for (const key of ["target_overall", "target_reading", "target_listening", "target_writing", "target_speaking"]) {
    bandOptions(form.elements.namedItem(key), student[key], key !== "target_overall");
  }
  form.addEventListener("submit", async (event) => {
    event.preventDefault();
    const button = form.querySelector("button");
    button.disabled = true;
    try {
      const changed = await request(`/rest/v1/student_profiles?user_id=eq.${encodeURIComponent(student.user_id)}`, {
        method: "PATCH", body: targetPayload(form), extraHeaders: { Prefer: "return=representation" },
      });
      if (!changed?.length) throw new Error("Targets were not changed. Refresh the page and check workspace access.");
      showMessage(`Targets saved for ${student.full_name}.`);
    } catch (error) { showMessage(error.message, true); }
    finally { button.disabled = false; }
  });
  el("students-list").append(card);
}

for (const select of el("invite-form").querySelectorAll("select")) {
  bandOptions(select, select.name === "target_overall" ? 6.5 : null, select.name !== "target_overall");
}

el("signin-form").addEventListener("submit", async (event) => {
  event.preventDefault();
  clearMessage();
  const data = new FormData(event.currentTarget);
  try {
    const result = await request("/auth/v1/token?grant_type=password", {
      method: "POST", auth: false,
      body: { email: data.get("email"), password: data.get("password") },
    });
    saveSession(result);
    await loadWorkspace();
  } catch (error) { showMessage(error.message, true); }
});

el("password-form").addEventListener("submit", async (event) => {
  event.preventDefault();
  const password = new FormData(event.currentTarget).get("password");
  try {
    await request("/auth/v1/user", { method: "PUT", body: { password } });
    setPasswordMode(false);
    showMessage("Password saved. Your account is ready.");
    await loadWorkspace();
  } catch (error) { showMessage(error.message, true); }
});

el("forgot-button").addEventListener("click", async () => {
  const email = el("signin-form").elements.email.value.trim();
  if (!email) return showMessage("Enter your email address first.", true);
  try {
    const redirectTo = `${location.origin}${location.pathname}`;
    await request(`/auth/v1/recover?redirect_to=${encodeURIComponent(redirectTo)}`, {
      method: "POST", auth: false, body: { email },
    });
    showMessage("If that account exists, a password reset link is on its way.");
  } catch (error) { showMessage(error.message, true); }
});

el("invite-form").addEventListener("submit", async (event) => {
  event.preventDefault();
  clearMessage();
  const form = event.currentTarget;
  const button = form.querySelector("button[type=submit]");
  const data = new FormData(form);
  button.disabled = true;
  try {
    const result = await request("/functions/v1/invite-student", {
      method: "POST",
      body: {
        email: String(data.get("email")).trim(),
        full_name: String(data.get("full_name")).trim(),
        ...targetPayload(form),
      },
    });
    form.reset();
    for (const select of form.querySelectorAll("select")) bandOptions(select, select.name === "target_overall" ? 6.5 : null, select.name !== "target_overall");
    showMessage(`Invitation sent to ${result.email}.`);
    await loadWorkspace();
  } catch (error) { showMessage(error.message, true); }
  finally { button.disabled = false; }
});

el("signout-button").addEventListener("click", async () => {
  try { await request("/auth/v1/logout", { method: "POST" }); }
  catch { /* Clear the local session even if the remote session has expired. */ }
  saveSession(null);
  currentContext = null;
  showSignedOut();
});

async function start() {
  if (location.protocol === "file:") {
    showSignedOut();
    showMessage("Open Tutor Bi at http://localhost:8000 so the sign-in script can run.", true);
    return;
  }
  const inviteOrRecovery = takeAuthTokensFromUrl();
  if (inviteOrRecovery) {
    setPasswordMode(true);
    showSignedOut();
    return;
  }
  if (!session?.access_token) return showSignedOut();
  try { await loadWorkspace(); }
  catch (error) {
    showMessage(error.message, true);
    showSignedOut();
  }
}

start();
