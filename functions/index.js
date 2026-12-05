const { onCall, HttpsError } = require("firebase-functions/v2/https");
const { initializeApp } = require("firebase-admin/app");
const { getAuth } = require("firebase-admin/auth");
const { getFirestore, FieldValue } = require("firebase-admin/firestore");

initializeApp();

exports.adminCreateDriver = onCall(async (request) => {
  if (!request.auth) {
    throw new HttpsError("unauthenticated", "Please sign in as an administrator.");
  }

  const db = getFirestore();
  const callerUid = request.auth.uid;
  const superAdmin = await db.collection("appConfig").doc("superAdmin").get();
  const admin = await db.collection("admins").doc(callerUid).get();
  const isSuperAdmin = superAdmin.exists && superAdmin.data().uid === callerUid;
  const isAdmin = admin.exists && admin.data().active === true;

  if (!isSuperAdmin && !isAdmin) {
    throw new HttpsError("permission-denied", "Only an active administrator can create drivers.");
  }

  const name = String(request.data?.name || "").trim();
  const email = String(request.data?.email || "").trim().toLowerCase();
  const phone = String(request.data?.phone || "").trim();
  const password = String(request.data?.password || "");
  const busId = String(request.data?.busId || "").trim();

  if (!name || !email || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) {
    throw new HttpsError("invalid-argument", "Enter a valid driver name and email address.");
  }
  if (password.length < 6) {
    throw new HttpsError("invalid-argument", "Driver password must contain at least 6 characters.");
  }
  if (!busId) {
    throw new HttpsError("invalid-argument", "Select a bus for this driver.");
  }

  const busRef = db.collection("buses").doc(busId);
  const busSnap = await busRef.get();
  if (!busSnap.exists || busSnap.data().active !== true) {
    throw new HttpsError("failed-precondition", "The selected bus does not exist or is inactive.");
  }
  if (busSnap.data().driverUid) {
    throw new HttpsError("already-exists", "This bus already has an assigned driver. Reassign it first.");
  }

  const auth = getAuth();
  let user;
  try {
    user = await auth.createUser({
      email,
      password,
      displayName: name,
      disabled: false,
    });
  } catch (error) {
    if (error.code === "auth/email-already-exists") {
      throw new HttpsError("already-exists", "An account already exists for this email address.");
    }
    throw new HttpsError("internal", error.message || "Could not create the driver account.");
  }

  try {
    const batch = db.batch();
    const profileRef = db.collection("driverProfiles").doc(user.uid);
    batch.set(profileRef, {
      uid: user.uid,
      name,
      email,
      phone,
      busId,
      busNumber: busSnap.data().busNumber || "",
      routeName: busSnap.data().routeName || "",
      status: "approved",
      active: true,
      createdBy: callerUid,
      createdAt: FieldValue.serverTimestamp(),
      assignedAt: FieldValue.serverTimestamp(),
      assignedBy: callerUid,
    });
    batch.update(busRef, {
      driverUid: user.uid,
      driverName: name,
      driverPhone: phone,
      updatedAt: FieldValue.serverTimestamp(),
    });
    await batch.commit();
  } catch (error) {
    await auth.deleteUser(user.uid).catch(() => {});
    throw new HttpsError("internal", "Driver account creation failed while saving the profile. Please retry.");
  }

  return {
    uid: user.uid,
    email,
    name,
    busId,
    busNumber: busSnap.data().busNumber || "",
  };
});
