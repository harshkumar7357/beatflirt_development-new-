# Beat Flirt — View Single Profile Page
# API Documentation + Validations

---

## 🔧 Base Configuration

| Property | Value |
|----------|-------|
| **Base API URL** | `https://app.beatflirtevent.com/App` |
| **Chat Image URL** | `https://app.beatflirtevent.com/assets/` |
| **Socket URL** | `https://node.technoderivation.com:3301/` |

---

## 🔐 Common Headers (All Requests)

```
Content-Type: application/json; charset=UTF-8
Access-Token: <from sessionStorage>
Access-Sign: <from sessionStorage>
```

### Auth Validation
- **Access Token** and **Access Sign** are stored in `sessionStorage`
- If no `Access-Token` exists → user is redirected to `/home` (logged out)
- On every page load: `this.tokenSaveService.getAccessToken() || this.router.navigateByUrl("/home")`

---

## 📸 PHOTOS TAB — APIs & Validations

---

### 1. Get All Profile Images (All Statuses)

| Property | Value |
|----------|-------|
| **Method** | `GET` |
| **URL** | `https://app.beatflirtevent.com/App/user/signle_user_profile_image` |
| **Payload** | None |

**Response:**
```json
{
  "status": 200,
  "data": [
    {
      "id": 1,
      "profile_image": "https://app.beatflirtevent.com/assets/uploads/...",
      "set_profile": "1"
    }
  ]
}
```

**UI Validation:**
- If `status != 200` → `profileDataImage` is set to `""` (empty)
- If `profileDataImage` array exists → first image `[0].profile_image` is shown as main avatar
- `set_profile == "1"` → image is marked as main profile picture

---

### 2. Get Approved Profile Images ✅

| Property | Value |
|----------|-------|
| **Method** | `GET` |
| **URL** | `https://app.beatflirtevent.com/App/user/signle_user_profile_approve_image` |
| **Payload** | None |

**Response:**
```json
{
  "status": 200,
  "data": [
    {
      "id": 1,
      "profile_image": "https://app.beatflirtevent.com/assets/uploads/...",
      "set_profile": "1"
    }
  ]
}
```

**UI Validation:**
- If `status != 200` → `profileDataApproveImage = ""`
- If data is empty → shows **"No Approve Images.."** message
- Each approved image shows:
  - ✅ Green "Approved" badge
  - 🗑️ Delete button
  - 🔘 "Set Profile" radio button (checked if `set_profile == "1"`)

---

### 3. Get Pending Profile Images ⏳

| Property | Value |
|----------|-------|
| **Method** | `GET` |
| **URL** | `https://app.beatflirtevent.com/App/user/signle_user_profile_pending_image` |
| **Payload** | None |

**Response:**
```json
{
  "status": 200,
  "data": [
    {
      "id": 3,
      "profile_image": "https://app.beatflirtevent.com/assets/uploads/...",
      "set_profile": "0"
    }
  ]
}
```

**UI Validation:**
- If `status != 200` → `profileDataPendingImage = ""`
- If data is empty → shows **"No Pending Images.."** message
- Each pending image shows:
  - ⏳ Yellow "Pending — Awaiting Approval" badge
  - 🗑️ Delete button
  - ❌ No "Set Profile" option (only approved images can be set as main)

---

### 4. Upload Profile Image (2-step process)

#### Step 1: Upload Image to Server

| Property | Value |
|----------|-------|
| **Method** | `POST` |
| **URL** | `https://app.beatflirtevent.com/App/upload/imageupload` |
| **Content-Type** | `application/json` |
| **Payload** | `{"image": "<base64_encoded_cropped_image>"}` |

**Response (Success):**
```json
{
  "status": 200,
  "message": "Image uploaded successfully",
  "data": "<uploaded_image_filename_or_path>"
}
```

**Response (Failure):**
```json
{
  "status": 400,
  "message": "<error_message>"
}
```

**Frontend Validations:**
- Image is **cropped before upload** using `image-cropper` component
- Cropper config:
  - `format: "png"`
  - `aspectRatio: 4/4` (1:1 square)
  - `resizeToWidth: 256` pixels
  - `maintainAspectRatio: false`
- If upload fails (`status != 200`) → shows `toastr.error(data.message, "Error!")`

#### Step 2: Save Image to Profile

| Property | Value |
|----------|-------|
| **Method** | `POST` |
| **URL** | `https://app.beatflirtevent.com/App/user/upload_profile_image` |
| **Payload** | `{"image": "<image_path_from_step_1>"}` |

**Response:**
```json
{
  "status": 200,
  "message": "Profile image uploaded successfully"
}
```

**Frontend Validations:**
- Step 2 only fires if Step 1 succeeds (`status == 200`)
- If Step 2 fails → shows `toastr.error(data.message, "Error!")`
- On success → closes crop modal, refreshes all profile data

---

### 5. Edit/Update Profile Image (2-step process)

#### Step 1: Upload New Image (same as #4 Step 1)

| Property | Value |
|----------|-------|
| **Method** | `POST` |
| **URL** | `https://app.beatflirtevent.com/App/upload/imageupload` |
| **Payload** | `{"image": "<base64_encoded_cropped_image>"}` |

#### Step 2: Update Existing Image Record

| Property | Value |
|----------|-------|
| **Method** | `POST` |
| **URL** | `https://app.beatflirtevent.com/App/user/edit_profile_image` |
| **Payload** | `{"image": "<image_path_from_step_1>", "id": "<existing_image_id>"}` |

**Frontend Validations:**
- Same cropper config as upload (1:1, 256px, PNG)
- `edit_image_id` is captured when user clicks edit on a specific image
- Step 2 only fires if Step 1 succeeds

---

### 6. Delete Profile Image

| Property | Value |
|----------|-------|
| **Method** | `POST` |
| **URL** | `https://app.beatflirtevent.com/App/user/delete_profile_image` |
| **Payload** | `{"image_id": "<image_id>"}` |

**Response:**
```json
{
  "status": 200,
  "message": "Profile image deleted successfully"
}
```

**Frontend Validations:**
- ⚠️ **Confirmation dialog**: `confirm("Are you sure Want to delete?")`
  - If user clicks **Cancel** → returns `false`, API not called
  - If user clicks **OK** → proceeds with delete
- Works for **both** approved and pending images
- On success → refreshes all profile data
- On failure → shows `toastr.error(data.message, "Error!")`

---

### 7. Set as Main/Primary Profile Image

| Property | Value |
|----------|-------|
| **Method** | `POST` |
| **URL** | `https://app.beatflirtevent.com/App/user/update_set_profile_image` |
| **Payload** | `{"image_id": "<image_id>"}` |

**Response:**
```json
{
  "status": 200,
  "message": "Profile image set as main successfully"
}
```

**Frontend Validations:**
- Only available on **approved** images (not pending)
- Triggered via radio button click with `image.id`
- On success → refreshes all profile data
- On failure → shows `toastr.error(data.message, "Error!")`

---

### 📌 Photos Tab — Content Validation Rules (Displayed on UI)

> **"Only high-quality images are approved. Avoid children, animals, weapons, or contact info."**

---

## 🎬 VIDEOS TAB — APIs & Validations

---

### 8. Get Approved Profile Videos ✅

| Property | Value |
|----------|-------|
| **Method** | `GET` |
| **URL** | `https://app.beatflirtevent.com/App/user/signle_user_profile_approve_video` |
| **Payload** | None |

**Response:**
```json
{
  "status": 200,
  "data": [
    {
      "id": 1,
      "profile_video": "https://app.beatflirtevent.com/assets/uploads/video.mp4"
    }
  ]
}
```

**UI Validation:**
- If `status != 200` → `profileDataApproveVideo = ""`
- If data is empty → shows **"No Approve Videos.."** message
- Each approved video shows:
  - ✅ "APPROVED" badge
  - 🎬 Video player with `controls` attribute, `height=300`
  - 🗑️ Delete button

---

### 9. Get Pending Profile Videos ⏳

| Property | Value |
|----------|-------|
| **Method** | `GET` |
| **URL** | `https://app.beatflirtevent.com/App/user/signle_user_profile_pending_video` |
| **Payload** | None |

**Response:**
```json
{
  "status": 200,
  "data": [
    {
      "id": 2,
      "profile_video": "https://app.beatflirtevent.com/assets/uploads/video_pending.mp4"
    }
  ]
}
```

**UI Validation:**
- If `status != 200` → `profileDataPendingVideo = ""`
- If data is empty → shows **"No Pending Videos.."** message
- Each pending video shows:
  - ⏳ "Awaiting Approval" badge with clock icon
  - 🎬 Video player with `controls`, `height=300`
  - 🗑️ Delete button

---

### 10. Upload Profile Video (2-step process)

#### Step 1: Upload Video File

| Property | Value |
|----------|-------|
| **Method** | `POST` |
| **URL** | `https://app.beatflirtevent.com/App/upload/video_upload` |
| **Content-Type** | `multipart/form-data` |
| **Payload** | FormData: `video: <file_object>` |

**Response:**
```json
{
  "status": 200,
  "data": {
    "file_name": "video_filename.mp4"
  }
}
```

**Frontend Validations:**
- `selectedFile = n.target.files[0]` — only **first file** is taken
- If no file selected → `this.selectedFile && this.videoupload()` — upload doesn't proceed
- If upload fails → shows `toastr.error(e.message, "Error!")`

#### Step 2: Save Video to Profile

| Property | Value |
|----------|-------|
| **Method** | `POST` |
| **URL** | `https://app.beatflirtevent.com/App/user/upload_profile_video` |
| **Payload** | `{"video": "<file_name_from_step_1>"}` |

**Frontend Validations:**
- Step 2 only fires if Step 1 succeeds (`status == 200`)
- On success → refreshes all profile data

---

### 11. Delete Profile Video

| Property | Value |
|----------|-------|
| **Method** | `POST` |
| **URL** | `https://app.beatflirtevent.com/App/user/delete_profile_video` |
| **Payload** | `{"video_id": "<video_id>"}` |

**Response:**
```json
{
  "status": 200,
  "message": "Profile video deleted successfully"
}
```

**Frontend Validations:**
- ⚠️ **Confirmation dialog**: `confirm("Are you sure Want to delete?")`
  - If **Cancel** → returns `false`, no API call
  - If **OK** → proceeds with delete
- Works for **both** approved and pending videos
- On success → refreshes all profile data

---

### 📌 Videos Tab — Content & Size Validation Rules (Displayed on UI)

**For Single Profile:**
> **"Maximum video size is 10MB. Formats supported: avi, wmv, mov, mp4."**

**For Couple Profile:**
> **"Maximum video size is 2MB. Formats supported: avi, wmv, mov, mp4."**

**Content Policy:**
> **"Helpdesk will make the final decision on whether your videos will be approved and posted. Videos with children, animals, weapons, URLs, or drug paraphernalia will not be posted. Politically or religiously offensive videos or videos with contact details, external links or referrals to other social networks will not be published either. Please make sure that all videos are yours. You can change your videos whenever you want."**

| Validation | Single Profile | Couple Profile |
|-----------|---------------|----------------|
| Max video size | **10 MB** | **2 MB** |
| Supported formats | avi, wmv, mov, mp4 | avi, wmv, mov, mp4 |
| Approval required | ✅ Yes (Helpdesk) | ✅ Yes (Helpdesk) |
| No children/animals/weapons | ✅ Enforced | ✅ Enforced |
| No contact info/URLs | ✅ Enforced | ✅ Enforced |
| No drug paraphernalia | ✅ Enforced | ✅ Enforced |

---

## 📁 ALBUMS TAB — APIs & Validations

---

### 12. Get All Albums

| Property | Value |
|----------|-------|
| **Method** | `GET` |
| **URL** | `https://app.beatflirtevent.com/App/user/get_all_album` |
| **Payload** | None |

**Response:**
```json
{
  "status": 200,
  "data": [
    {
      "id": 1,
      "album_name": "My Album",
      "album_password": "password123",
      "image": "<album_cover_image>"
    }
  ]
}
```

**UI Validation:**
- If `status != 200 && status != "200"` → `allAlbumData = ""`
- Each album shows dropdown menu: Add Photo, Add Video, Name & Password, View, Delete

---

### 13. Get Pending Album Images ⏳

| Property | Value |
|----------|-------|
| **Method** | `GET` |
| **URL** | `https://app.beatflirtevent.com/App/user/get_all_pending_album_image` |
| **Payload** | None |

**Response:**
```json
{
  "status": 200,
  "data": [
    {
      "id": 1,
      "image": "<image_url>",
      "album_id": 1,
      "album_name": "My Album"
    }
  ]
}
```

---

### 14. Get Approved Album Images ✅

| Property | Value |
|----------|-------|
| **Method** | `GET` |
| **URL** | `https://app.beatflirtevent.com/App/user/get_all_approve_album_image` |
| **Payload** | None |

**Response:**
```json
{
  "status": 200,
  "data": [
    {
      "id": 2,
      "image": "<image_url>",
      "album_id": 1,
      "album_name": "My Album"
    }
  ]
}
```

---

### 15. Get Album Details

| Property | Value |
|----------|-------|
| **Method** | `POST` |
| **URL** | `https://app.beatflirtevent.com/App/user/get_album_details` |
| **Payload** | `{"album_id": "<album_id>"}` |

**Response:**
```json
{
  "status": 200,
  "data": {
    "id": 1,
    "album_name": "My Album",
    "album_password": "password123"
  }
}
```

---

### 16. Get Album Images

| Property | Value |
|----------|-------|
| **Method** | `POST` |
| **URL** | `https://app.beatflirtevent.com/App/user/get_album_image` |
| **Payload** | `{"album_id": "<album_id>"}` |

**Response:**
```json
{
  "status": 200,
  "data": [
    {
      "id": 1,
      "image": "<image_url>",
      "album_id": 1
    }
  ]
}
```

---

### 17. Create Album

| Property | Value |
|----------|-------|
| **Method** | `POST` |
| **URL** | `https://app.beatflirtevent.com/App/user/create_profile_album` |
| **Payload** | `{"album_name": "<name>", "album_password": "<password>"}` |

**Response:**
```json
{
  "status": 200,
  "message": "Album created successfully"
}
```

**Frontend Validations:**
- ❌ If `album_name == ""` → `toastr.error("Enter album name", "Error!")` — API NOT called
- ❌ If `album_password == ""` → `toastr.error("Enter album password", "Error!")` — API NOT called
- ✅ Both fields are **required** before API call
- Values are read via jQuery: `$("#album_name").val()` and `$("#album_password").val()`

---

### 18. Update Album

| Property | Value |
|----------|-------|
| **Method** | `POST` |
| **URL** | `https://app.beatflirtevent.com/App/user/update_profile_album` |
| **Payload** | `{"album_name": "<name>", "album_password": "<password>", "album_id": "<album_id>"}` |

**Response:**
```json
{
  "status": 200,
  "message": "Album updated successfully"
}
```

**Frontend Validations:**
- ❌ If `album_name == ""` → `toastr.error("Enter album name", "Error!")` — API NOT called
- ❌ If `album_password == ""` → `toastr.error("Enter album password", "Error!")` — API NOT called
- ✅ Both fields are **required** before API call
- Values are read via jQuery: `$("#album_name_edit").val()` and `$("#album_password_edit").val()`

---

### 19. Delete Album

| Property | Value |
|----------|-------|
| **Method** | `POST` |
| **URL** | `https://app.beatflirtevent.com/App/user/delete_album` |
| **Payload** | `{"album_id": "<album_id>"}` |

**Response:**
```json
{
  "status": 200,
  "message": "Album deleted successfully"
}
```

**Frontend Validations:**
- ⚠️ **Confirmation dialog**: `confirm("Are you sure Want to delete?")`
  - If **Cancel** → returns `false`, no API call
  - If **OK** → proceeds with delete
- Note: On both success and failure, it calls `this.getProfileData()` to refresh

---

### 20. Upload Multiple Album Images (2-step process)

#### Step 1: Upload Multiple Images

| Property | Value |
|----------|-------|
| **Method** | `POST` |
| **URL** | `https://app.beatflirtevent.com/App/upload/imageuploadMultiple` |
| **Payload** | `{"image": [{"image": "<base64_1>"}, {"image": "<base64_2>"}, ...]}` |

**Response:**
```json
{
  "status": 200,
  "message": "Images uploaded successfully",
  "data": [
    {"image_name": "<image_path_1>"},
    {"image_name": "<image_path_2>"}
  ]
}
```

**Frontend Validations:**
- ❌ If `n.target.files.length > 6` → `toastr.error("Maximum 5 images accepted", "Error!")` — **upload blocked**
- ✅ **Maximum 5 images** per album batch upload
- Each image is individually cropped with same settings:
  - `format: "png"`
  - `aspectRatio: 4/4` (1:1 square)
  - `resizeToWidth: 256` pixels
  - `maintainAspectRatio: false`
  - Cropper has `max-height: 450px`, `min-height: 400px`
- User can crop each image individually before saving all

#### Step 2: Save Each Image to Album (called in a loop)

| Property | Value |
|----------|-------|
| **Method** | `POST` |
| **URL** | `https://app.beatflirtevent.com/App/user/single_user_mutiple_album_image` |
| **Payload** | `{"image": "<image_path>", "album_id": "<album_id>"}` |

**Response:**
```json
{
  "status": 200,
  "message": "Album image added successfully"
}
```

**Frontend Validations:**
- This API is called **once per image** in a `for...of` loop
- If any single image fails → shows error toast
- On all success → closes modal, refreshes profile data

---

### 21. Upload Album Video (2-step process)

#### Step 1: Upload Video File

| Property | Value |
|----------|-------|
| **Method** | `POST` |
| **URL** | `https://app.beatflirtevent.com/App/upload/video_upload` |
| **Content-Type** | `multipart/form-data` |
| **Payload** | FormData: `video: <file_object>` |

**Response:**
```json
{
  "status": 200,
  "data": {
    "file_name": "video_filename.mp4"
  }
}
```

**Frontend Validations:**
- `selectedFileAlbumVideo = n.target.files[0]` — only first file
- If no file selected → `this.selectedFileAlbumVideo && this.videouploadalbum()` — upload blocked
- If upload fails → shows `toastr.error(e.message, "Error!")`

#### Step 2: Save Video to Album

| Property | Value |
|----------|-------|
| **Method** | `POST` |
| **URL** | `https://app.beatflirtevent.com/App/user/upload_profile_album_video` |
| **Payload** | `{"video": "<file_name_from_step_1>", "album_id": "<album_id>"}` |

**Response:**
```json
{
  "status": 200,
  "message": "Album video uploaded successfully"
}
```

---

## 🛡️ COMPLETE VALIDATION SUMMARY

### A. Authentication & Authorization

| Validation | Where | Behavior |
|-----------|-------|----------|
| Access Token check | Page load | If missing → redirect to `/home` |
| Access Token in headers | Every API call | Sent as `Access-Token` header |
| Access Sign in headers | Every API call | Sent as `Access-Sign` header |
| Membership check | On login | `/user/check_login_user_membership` — saves expiry to sessionStorage |

### B. Photos Tab Validations

| Validation | Rule | Error Message |
|-----------|------|--------------|
| Image format | PNG (set by cropper `format: "png"`) | — |
| Image aspect ratio | 1:1 (4/4) | — |
| Image resize width | 256px max width | — |
| Image crop | Required before upload | — |
| Content policy | No children, animals, weapons, contact info | "Only high-quality images are approved. Avoid children, animals, weapons, or contact info." |
| API response | `status == 200` check | Toast error with server message |
| Set as main | Only on approved images | — |
| Delete | Confirmation dialog required | "Are you sure Want to delete?" |

### C. Videos Tab Validations

| Validation | Single Profile | Couple Profile |
|-----------|---------------|----------------|
| **Max file size** | **10 MB** | **2 MB** |
| **Supported formats** | avi, wmv, mov, mp4 | avi, wmv, mov, mp4 |
| File selection | Only 1 file at a time | Only 1 file at a time |
| No file selected | Upload blocked | Upload blocked |
| Content policy | No children/animals/weapons/URLs/drugs/contact info | Same |
| Approval | Required (Helpdesk) | Required (Helpdesk) |
| Delete | Confirmation dialog | Confirmation dialog |
| API response | `status == 200` check | `status == 200` check |

### D. Albums Tab Validations

| Validation | Rule | Error Message |
|-----------|------|--------------|
| Album name | **Required** (cannot be empty) | "Enter album name" |
| Album password | **Required** (cannot be empty) | "Enter album password" |
| Album image count | **Max 5 per batch** | "Maximum 5 images accepted" |
| Album image format | PNG (cropper `format: "png"`) | — |
| Album image aspect | 1:1 (4/4) | — |
| Album image resize | 256px max width | — |
| Album video | Same rules as profile video | Same as Videos tab |
| Delete album | Confirmation dialog required | "Are you sure Want to delete?" |
| Album name input | jQuery `$("#album_name").val()` | — |
| Album password input | jQuery `$("#album_password").val()` | — |

### E. API Response Status Validation (All Endpoints)

| Status | Behavior |
|--------|----------|
| `200` or `"200"` (string) | ✅ Success — show success toast, refresh data |
| Any other status | ❌ Error — show error toast with `data.message` |
| HTTP error | ❌ Error — preloader hidden, no specific message |

### F. UI Empty State Messages

| Tab | Condition | Message |
|-----|-----------|---------|
| Photos | No approved images | "No Approve Images.." |
| Photos | No pending images | "No Pending Images.." |
| Videos | No approved videos | "No Approve Videos.." |
| Videos | No pending videos | "No Pending Videos.." |
| Albums | No albums found | "No Record Found....." |

### G. Loading States

| Action | Behavior |
|--------|----------|
| Before any API call | `$("#preloader-active").show()` |
| After API response | `$("#preloader-active").hide()` |
| After error | `$("#preloader-active").hide()` |

---

## 🔄 Approval Flow Diagram

```
┌─────────────────────────────────────────────────────┐
│                  USER UPLOADS                        │
│  Photo (base64) → /upload/imageupload               │
│  Video (FormData) → /upload/video_upload             │
└─────────────────────┬───────────────────────────────┘
                      │
                      ▼
┌─────────────────────────────────────────────────────┐
│              STATUS: PENDING ⏳                      │
│  /user/signle_user_profile_pending_image            │
│  /user/signle_user_profile_pending_video            │
│  /user/get_all_pending_album_image                  │
│                                                      │
│  Shows: Yellow "Pending/Awaiting Approval" badge     │
│  Actions: Delete only                                │
└─────────────────────┬───────────────────────────────┘
                      │
                      ▼  (Admin/Helpdesk reviews)
┌─────────────────────────────────────────────────────┐
│             STATUS: APPROVED ✅                      │
│  /user/signle_user_profile_approve_image            │
│  /user/signle_user_profile_approve_video            │
│  /user/get_all_approve_album_image                  │
│                                                      │
│  Shows: Green "Approved" badge                       │
│  Actions: Delete + Set as Main (photos only)         │
└─────────────────────────────────────────────────────┘
```

---

## ⚠️ Notable Observations

1. **No client-side file size validation** — The 10MB/2MB video limits are displayed as text but NOT enforced in JavaScript. The check is likely server-side only.
2. **No client-side file type validation** — No `accept` attribute on file inputs. Format restrictions are informational only; actual enforcement is server-side.
3. **Album password is sent in plain text** — No encryption on the `album_password` field.
4. **Status check is loose** — Both `200` (number) and `"200"` (string) are accepted: `status==200||status==="200"`.
5. **"Set Main" only on approved** — Pending images cannot be set as profile picture.
6. **Cropped image always PNG** — Regardless of original format, cropper outputs PNG.
7. **256px max width** — All images are resized to max 256px width before upload.
8. **No concurrent upload protection** — No debouncing or disable on upload buttons during API call.
