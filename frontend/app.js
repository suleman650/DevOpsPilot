const productsGrid = document.querySelector("#products-grid");
const productsMessage = document.querySelector("#products-message");
const authForm = document.querySelector("#auth-form");
const authMessage = document.querySelector("#auth-message");
const authView = document.querySelector("#auth-view");
const signedInView = document.querySelector("#signed-in-view");
const authTitle = document.querySelector("#account-title");
const authSubmit = document.querySelector("#auth-submit");
const loginTab = document.querySelector("#login-tab");
const signupTab = document.querySelector("#signup-tab");
let authMode = "login";
let currentUser = null;

async function requestJson(path, options = {}) {
  const response = await fetch(path, {
    ...options,
    headers: {
      ...(options.body ? { "Content-Type": "application/json" } : {}),
      ...(options.headers || {}),
    },
  });
  const responseText = await response.text();
  let data = {};

  if (responseText) {
    try {
      data = JSON.parse(responseText);
    } catch {
      if (!response.ok) {
        throw new Error(`The request failed (${response.status}).`);
      }
      throw new Error("The service returned an unreadable response.");
    }
  }

  if (!response.ok) {
    throw new Error(
      data.error?.message || `The request failed (${response.status}).`,
    );
  }
  return data;
}

function showMessage(element, message, kind = "") {
  element.textContent = message;
  element.classList.toggle("is-error", kind === "error");
  element.classList.toggle("is-success", kind === "success");
}

function formatPrice(price) {
  return new Intl.NumberFormat(undefined, {
    style: "currency",
    currency: "USD",
  }).format(price);
}

function renderProducts(products) {
  productsGrid.replaceChildren();

  if (!Array.isArray(products) || products.length === 0) {
    showMessage(productsMessage, "There are no products to show yet.");
    return;
  }

  showMessage(productsMessage, `${products.length} essentials in the collection.`);
  for (const product of products) {
    const card = document.createElement("article");
    card.className = "product-card";

    const art = document.createElement("div");
    art.className = "product-art";
    art.setAttribute("aria-hidden", "true");
    art.textContent = product.name.slice(0, 1).toUpperCase();

    const name = document.createElement("h3");
    name.textContent = product.name;

    const meta = document.createElement("div");
    meta.className = "product-meta";
    const price = document.createElement("span");
    price.className = "product-price";
    price.textContent = formatPrice(product.price);
    const stock = document.createElement("span");
    stock.className = "product-stock";
    stock.textContent = `${product.stock} in stock`;
    meta.append(price, stock);

    const form = document.createElement("form");
    form.className = "order-form";
    form.dataset.productId = String(product.id);

    const quantity = document.createElement("input");
    quantity.className = "quantity-input";
    quantity.type = "number";
    quantity.name = "quantity";
    quantity.min = "1";
    quantity.max = String(product.stock);
    quantity.value = "1";
    quantity.required = true;
    quantity.setAttribute("aria-label", `Quantity for ${product.name}`);

    const orderButton = document.createElement("button");
    orderButton.className = "primary-button";
    orderButton.type = "submit";
    orderButton.textContent = product.stock > 0 ? "Place order" : "Sold out";
    orderButton.disabled = product.stock < 1;
    form.append(quantity, orderButton);

    card.append(art, name, meta, form);
    productsGrid.append(card);
  }
}

async function loadProducts() {
  showMessage(productsMessage, "Loading the collection…");
  try {
    renderProducts(await requestJson("/api/products"));
  } catch (error) {
    productsGrid.replaceChildren();
    showMessage(productsMessage, error.message, "error");
  }
}

function updateAuthMode(mode) {
  authMode = mode;
  const isLogin = mode === "login";
  loginTab.classList.toggle("is-active", isLogin);
  signupTab.classList.toggle("is-active", !isLogin);
  loginTab.setAttribute("aria-selected", String(isLogin));
  signupTab.setAttribute("aria-selected", String(!isLogin));
  authTitle.textContent = isLogin ? "Your account" : "Create an account";
  authSubmit.textContent = isLogin ? "Sign in" : "Create account";
  document.querySelector("#password").autocomplete = isLogin
    ? "current-password"
    : "new-password";
  showMessage(authMessage, "");
}

function showSignedIn(user, token) {
  currentUser = user;
  sessionStorage.setItem("storefront-token", token);
  authView.hidden = true;
  signedInView.hidden = false;
  document.querySelector("#signed-in-title").textContent = "Welcome";
  document.querySelector("#signed-in-email").textContent = user.email;
}

function signOut(message = "") {
  currentUser = null;
  sessionStorage.removeItem("storefront-token");
  signedInView.hidden = true;
  authView.hidden = false;
  authForm.reset();
  updateAuthMode("login");
  showMessage(authMessage, message);
}

async function restoreSession() {
  const token = sessionStorage.getItem("storefront-token");
  if (!token) return;

  try {
    const response = await requestJson("/api/users/me", {
      headers: { Authorization: `Bearer ${token}` },
    });
    currentUser = response.user;
    authView.hidden = true;
    signedInView.hidden = false;
    document.querySelector("#signed-in-email").textContent = currentUser.email;
  } catch (error) {
    signOut(`Could not restore your session. Please sign in again. ${error.message}`);
  }
}

authForm.addEventListener("submit", async (event) => {
  event.preventDefault();
  const email = document.querySelector("#email").value.trim();
  const password = document.querySelector("#password").value;
  const route = authMode === "login" ? "/api/users/login" : "/api/users/signup";

  authSubmit.disabled = true;
  showMessage(authMessage, authMode === "login" ? "Signing in…" : "Creating account…");
  try {
    if (authMode === "signup") {
      await requestJson(route, {
        method: "POST",
        body: JSON.stringify({ email, password }),
      });
    }
    const session = await requestJson("/api/users/login", {
      method: "POST",
      body: JSON.stringify({ email, password }),
    });
    showSignedIn(session.user, session.token);
  } catch (error) {
    showMessage(authMessage, error.message, "error");
  } finally {
    authSubmit.disabled = false;
  }
});

productsGrid.addEventListener("submit", async (event) => {
  const form = event.target.closest(".order-form");
  if (!form) return;
  event.preventDefault();

  if (!currentUser) {
    showMessage(authMessage, "Sign in or create an account to place an order.", "error");
    document.querySelector("#email").focus();
    document.querySelector("#account").scrollIntoView({ behavior: "smooth" });
    return;
  }

  const quantity = Number(new FormData(form).get("quantity"));
  if (!Number.isInteger(quantity) || quantity < 1) {
    showMessage(productsMessage, "Choose a quantity of at least one.", "error");
    return;
  }

  const button = form.querySelector("button");
  button.disabled = true;
  button.textContent = "Placing order…";
  try {
    const order = await requestJson("/api/orders", {
      method: "POST",
      body: JSON.stringify({
        userId: currentUser.id,
        productId: Number(form.dataset.productId),
        quantity,
      }),
    });
    showMessage(
      productsMessage,
      `Order #${order.id} placed — ${formatPrice(Number(order.total_price))}.`,
      "success",
    );
  } catch (error) {
    showMessage(productsMessage, error.message, "error");
  } finally {
    button.disabled = false;
    button.textContent = "Place order";
  }
});

loginTab.addEventListener("click", () => updateAuthMode("login"));
signupTab.addEventListener("click", () => updateAuthMode("signup"));
document.querySelector("#sign-out").addEventListener("click", () => signOut());
document.querySelector("#refresh-products").addEventListener("click", loadProducts);

loadProducts();
restoreSession();
