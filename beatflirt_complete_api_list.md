# BEAT FLIRT — Complete API List with Payloads & Responses

**Base URL:** `https://app.beatflirtevent.com/App`

**Auth Headers (all authenticated requests):**
```json
{
  "Content-Type": "application/json",
  "Access-Token": "<token>",
  "Access-Sign": "<sign>"
}
```

---

## 1. AUTH APIs

---

### #1 POST `/auth/login`
**URL:** `https://app.beatflirtevent.com/App/auth/login`
```json
// REQUEST
{
  "username": "string",
  "password": "string"
}

// RESPONSE 200
{
  "status": 200,
  "message": "string",
  "data": {
    "token": "string",
    "sign": "string",
    "userid": "string",
    "profile_type": "single | couple",
    "email": "string",
    "username": "string"
  }
}
```

---

### #2 POST `/auth/registration`
**URL:** `https://app.beatflirtevent.com/App/auth/registration`
```json
// REQUEST (Single)
{
  "email": "string",
  "password": "string",
  "username": "string",
  "profile_type": "single",
  "single_profile_gender_from": "1|2|3",
  "single_full_name": "",
  "couple_profile_gender_from": "",
  "couple_profile_gender_to": "",
  "couple_full_name_from": "",
  "couple_full_name_to": "",
  "lat": "number",
  "lng": "number",
  "city_name": "string",
  "place_id": "string",
  "map_url": "string",
  "formatted_address": "string",
  "image_type": "male.png|female.png|transgender.png",
  "gender_profile_type": "Male|Female|Transgender",
  "filter_profile_type": "Male|Female|Transgender"
}

// REQUEST (Couple)
{
  "email": "string",
  "password": "string",
  "username": "string",
  "profile_type": "couple",
  "single_profile_gender_from": "",
  "single_full_name": "",
  "couple_profile_gender_from": "1|2|3",
  "couple_profile_gender_to": "1|2|3",
  "couple_full_name_from": "",
  "couple_full_name_to": "",
  "lat": "number",
  "lng": "number",
  "city_name": "string",
  "place_id": "string",
  "map_url": "string",
  "formatted_address": "string",
  "image_type": "male-male.png|male-female.png|female-female.png|...",
  "gender_profile_type": "Male | Male|Male | Female|...",
  "filter_profile_type": "Couple"
}

// RESPONSE 200
{
  "status": 200,
  "message": "string"
}
```

---

### #3 POST `/auth/forgot_password`
**URL:** `https://app.beatflirtevent.com/App/auth/forgot_password`
```json
// REQUEST
{
  "email": "string"
}

// RESPONSE 200
{
  "status": "200",
  "message": "string"
}
```

---

### #4 POST `/auth/forgot_username`
**URL:** `https://app.beatflirtevent.com/App/auth/forgot_username`
```json
// REQUEST
{
  "email": "string"
}

// RESPONSE 200
{
  "status": "200",
  "message": "string"
}
```

---

### #5 POST `/auth/reset_password`
**URL:** `https://app.beatflirtevent.com/App/auth/reset_password`
```json
// REQUEST
{
  "password": "string",
  "username": "string"
}

// RESPONSE 200
{
  "status": 200,
  "message": "string"
}
```

---

### #6 POST `/auth/get_user_verification`
**URL:** `https://app.beatflirtevent.com/App/auth/get_user_verification`
```json
// REQUEST
{
  "user_id": "string",
  "profile_type": "string",
  "username": "string"
}

// RESPONSE 200
{
  "status": 200,
  "message": "string"
}
```

---

### #7 POST `/auth/getState`
**URL:** `https://app.beatflirtevent.com/App/auth/getState`
```json
// REQUEST
{
  "country_id": "string"
}

// RESPONSE 200
{
  "status": 200,
  "data": [{ "id": "string", "name": "string" }]
}
```

---

### #8 POST `/auth/getCity`
**URL:** `https://app.beatflirtevent.com/App/auth/getCity`
```json
// REQUEST
{
  "state_id": "string"
}

// RESPONSE 200
{
  "status": 200,
  "data": [{ "id": "string", "name": "string" }]
}
```

---

### #9 GET `/auth/getCountry`
**URL:** `https://app.beatflirtevent.com/App/auth/getCountry`
```json
// REQUEST: No payload

// RESPONSE 200
{
  "status": 200,
  "data": [{ "id": "string", "name": "string" }]
}
```

---

### #10 GET `/auth/term_policy`
**URL:** `https://app.beatflirtevent.com/App/auth/term_policy`
```json
// REQUEST: No payload

// RESPONSE 200
{
  "status": 200,
  "data": [{ "terms_and_conditions": "string" }]
}
```

---

### #11 GET `/auth/privecy_policy`
**URL:** `https://app.beatflirtevent.com/App/auth/privecy_policy`
```json
// REQUEST: No payload

// RESPONSE 200
{
  "status": 200,
  "data": [{ "privacy_policy": "string" }]
}
```

---

### #12 GET `/auth/event_terms_condition`
**URL:** `https://app.beatflirtevent.com/App/auth/event_terms_condition`
```json
// REQUEST: No payload

// RESPONSE 200
{
  "status": 200,
  "data": [{ "event_terms_condition": "string" }]
}
```

---

### #13 GET `/auth/pay_per_click_terms_condition`
**URL:** `https://app.beatflirtevent.com/App/auth/pay_per_click_terms_condition`
```json
// REQUEST: No payload

// RESPONSE 200
{
  "status": 200,
  "data": [{ "pay_per_click_terms": "string" }]
}
```

---

### #14 GET `/auth/getLandingPageData`
**URL:** `https://app.beatflirtevent.com/App/auth/getLandingPageData`
```json
// REQUEST: No payload

// RESPONSE 200
{
  "status": "200",
  "data": [{
    "slider_image": "string",
    "...": "other landing page data"
  }]
}
```

---

## 2. USER APIs

---

### #15 GET `/user/me`
**URL:** `https://app.beatflirtevent.com/App/user/me`
```json
// REQUEST: No payload

// RESPONSE 200
{
  "status": "200",
  "data": {
    "username": "string",
    "email": "string",
    "userid": "string",
    "profile_type": "single|couple",
    "profile_image": "string"
  }
}
```

---

### #16 GET `/user/logout`
**URL:** `https://app.beatflirtevent.com/App/user/logout`
```json
// REQUEST: No payload

// RESPONSE 200
{
  "status": 200,
  "message": "string"
}
```

---

### #17 GET `/user/signle_user_profile_image`
**URL:** `https://app.beatflirtevent.com/App/user/signle_user_profile_image`
```json
// REQUEST: No payload

// RESPONSE 200
{
  "status": 200,
  "data": [{ "profile_image": "string" }]
}
```

---

### #18 GET `/user/signle_user_profile`
**URL:** `https://app.beatflirtevent.com/App/user/signle_user_profile`
```json
// REQUEST: No payload

// RESPONSE 200
{
  "status": 200,
  "data": {
    "text": "string",
    "comment": "string",
    "person1_name": "string",
    "person1_dob": "string",
    "person1_body_hair": "string",
    "person1_height": "string",
    "person1_weight": "string",
    "person1_body_type": "string",
    "person1_ethnic_background": "string",
    "person1_smoking": "string",
    "person1_drinking": "string",
    "person1_piercings": "string",
    "person1_tattoos": "string",
    "person1_language_spoken": "string",
    "person1_circumcised": "string",
    "person1_intelligence_importance": "string",
    "person1_sexuality": "string",
    "person1_relationship_orientation": "string",
    "person1_looks_important": "string",
    "distance": "number",
    "couple_male_female_swingers": 0,
    "couple_male_female_hookup_meetup": 0,
    "couple_female_female_swingers": 0,
    "couple_female_female_hookup_meetup": 0,
    "couple_male_male_swingers": 0,
    "couple_male_male_hookup_meetup": 0,
    "couple_male_swingers": 0,
    "couple_male_hookup_meetup": 0,
    "couple_female_swingers": 0,
    "couple_female_hookup_meetup": 0,
    "couple_transgender_swingers": 0,
    "couple_transgender_hookup_meetup": 0
  }
}
```

---

### #19 GET `/user/signle_user_profile_approve_image`
**URL:** `https://app.beatflirtevent.com/App/user/signle_user_profile_approve_image`
```json
// REQUEST: No payload

// RESPONSE 200
{
  "status": 200,
  "data": []
}
```

---

### #20 GET `/user/signle_user_profile_pending_image`
**URL:** `https://app.beatflirtevent.com/App/user/signle_user_profile_pending_image`
```json
// REQUEST: No payload

// RESPONSE 200
{
  "status": 200,
  "data": []
}
```

---

### #21 GET `/user/signle_user_profile_approve_video`
**URL:** `https://app.beatflirtevent.com/App/user/signle_user_profile_approve_video`
```json
// REQUEST: No payload

// RESPONSE 200
{
  "status": 200,
  "data": []
}
```

---

### #22 GET `/user/signle_user_profile_pending_video`
**URL:** `https://app.beatflirtevent.com/App/user/signle_user_profile_pending_video`
```json
// REQUEST: No payload

// RESPONSE 200
{
  "status": 200,
  "data": []
}
```

---

### #23 GET `/user/getusername/{username}`
**URL:** `https://app.beatflirtevent.com/App/user/getusername/{username}`
```json
// REQUEST: No payload (username is in URL path)

// RESPONSE — Username Available
{
  "status": "404",
  "message": "Username available"
}

// RESPONSE — Username Taken
{
  "status": 200,
  "message": "Username already exists"
}
```

---

### #24 GET `/user/privacy_details`
**URL:** `https://app.beatflirtevent.com/App/user/privacy_details`
```json
// REQUEST: No payload

// RESPONSE 200
{
  "status": 200,
  "data": {
    "show_profile_image": 0,
    "show_age": 0,
    "show_gender": 0,
    "show_location": 0,
    "show_relationship": 0,
    "show_online_status": 0,
    "show_search_result": 0,
    "show_appear_in_search_results": 0,
    "show_interests_preferences": 0,
    "show_language_preferences": 0,
    "show_activity_visit_comments_like": 0,
    "show_notification_new_message": 0,
    "show_notification_friend_request": 0,
    "show_notification_like": 0,
    "show_notification_validation": 0,
    "profile_show_everyone_or_friend": "string",
    "profile_show_countries": "string",
    "profile_show_countries_lat": "string",
    "profile_show_countries_lng": "string"
  }
}
```

---

### #25 GET `/user/delete_account`
**URL:** `https://app.beatflirtevent.com/App/user/delete_account`
```json
// REQUEST: No payload

// RESPONSE 200
{
  "status": 200,
  "message": "string"
}
```

---

### #26 GET `/user/get_all_album`
**URL:** `https://app.beatflirtevent.com/App/user/get_all_album`
```json
// REQUEST: No payload

// RESPONSE 200
{
  "status": 200,
  "data": []
}
```

---

### #27 GET `/user/get_all_approve_album_image`
**URL:** `https://app.beatflirtevent.com/App/user/get_all_approve_album_image`
```json
// REQUEST: No payload

// RESPONSE 200
{
  "status": 200,
  "data": []
}
```

---

### #28 GET `/user/get_all_pending_album_image`
**URL:** `https://app.beatflirtevent.com/App/user/get_all_pending_album_image`
```json
// REQUEST: No payload

// RESPONSE 200
{
  "status": 200,
  "data": []
}
```

---

### #29 POST `/user/check_login_user_membership`
**URL:** `https://app.beatflirtevent.com/App/user/check_login_user_membership`
```json
// REQUEST
{}

// RESPONSE 200
{
  "status": "200",
  "membership_expire": "string"
}
```

---

### #30 POST `/user/edit_single_profile_details`
**URL:** `https://app.beatflirtevent.com/App/user/edit_single_profile_details`
```json
// REQUEST
{
  "person1_name": "string",
  "person1_dob": "string",
  "text": "string",
  "comment": "string",
  "person1_body_hair": "string",
  "person1_height": "string",
  "person1_weight": "string",
  "person1_body_type": "string",
  "person1_ethnic_background": "string",
  "person1_piercings": "string",
  "person1_tattoos": "string",
  "person1_language_spoken": "string",
  "person1_circumcised": "string",
  "person1_smoking": "string",
  "person1_drinking": "string",
  "person1_intelligence_importance": "string",
  "person1_sexuality": "string",
  "person1_relationship_orientation": "string",
  "person1_looks_important": "string"
}

// RESPONSE 200
{
  "status": 200,
  "message": "string"
}
```

---

### #31 POST `/user/edit_single_profile_interest`
**URL:** `https://app.beatflirtevent.com/App/user/edit_single_profile_interest`
```json
// REQUEST
{
  "couple_male_female_swingers": 0,
  "couple_male_female_hookup_meetup": 0,
  "couple_female_female_swingers": 0,
  "couple_female_female_hookup_meetup": 0,
  "couple_male_male_swingers": 0,
  "couple_male_male_hookup_meetup": 0,
  "couple_male_swingers": 0,
  "couple_male_hookup_meetup": 0,
  "couple_female_swingers": 0,
  "couple_female_hookup_meetup": 0,
  "couple_transgender_swingers": 0,
  "couple_transgender_hookup_meetup": 0
}

// RESPONSE 200
{
  "status": 200,
  "message": "string"
}
```

---

### #32 POST `/user/update_single_profile_interest`
**URL:** `https://app.beatflirtevent.com/App/user/update_single_profile_interest`
```json
// REQUEST — same as #31

// RESPONSE 200
{
  "status": 200,
  "message": "string"
}
```

---

### #33 POST `/user/edit_couple_profile_details`
**URL:** `https://app.beatflirtevent.com/App/user/edit_couple_profile_details`
```json
// REQUEST
{
  "text": "string",
  "comment": "string",
  "person1_dob": "string",
  "person1_body_hair": "string",
  "height1_type": "string",
  "weight1_type": "string",
  "person1_height": "string",
  "person1_weight": "string",
  "person1_body_type": "string",
  "person1_ethnic_background": "string",
  "person1_piercings": "string",
  "person1_tattoos": "string",
  "person1_language_spoken": "string",
  "person1_circumcised": "string",
  "person1_smoking": "string",
  "person1_drinking": "string",
  "person1_looks_important": "string",
  "person1_intelligence_importance": "string",
  "person1_sexuality": "string",
  "person1_relationship_orientation": "string",
  "person2_dob": "string",
  "person2_body_hair": "string",
  "person2_height": "string",
  "person2_weight": "string",
  "person2_body_type": "string",
  "person2_ethnic_background": "string",
  "person2_piercings": "string",
  "person2_tattoos": "string",
  "person2_language_spoken": "string",
  "person2_circumcised": "string",
  "person2_smoking": "string",
  "person2_drinking": "string",
  "person2_intelligence_importance": "string",
  "person2_sexuality": "string",
  "person2_relationship_orientation": "string",
  "person2_looks_important": "string"
}

// RESPONSE 200
{
  "status": 200,
  "message": "string"
}
```

---

### #34 POST `/user/update_couple_profile_interest`
**URL:** `https://app.beatflirtevent.com/App/user/update_couple_profile_interest`
```json
// REQUEST
{
  "couple_male_female_swingers": 0,
  "couple_male_female_hookup_meetup": 0,
  "couple_female_female_swingers": 0,
  "couple_female_female_hookup_meetup": 0,
  "couple_male_male_swingers": 0,
  "couple_male_male_hookup_meetup": 0,
  "couple_male_swingers": 0,
  "couple_male_hookup_meetup": 0,
  "couple_female_swingers": 0,
  "couple_female_hookup_meetup": 0,
  "couple_transgender_swingers": 0,
  "couple_transgender_hookup_meetup": 0,
  "profile_type": "couple",
  "text": "string",
  "comment": "string",
  "person1_dob": "string",
  "person1_body_hair": "string",
  "height1_type": "string",
  "weight1_type": "string",
  "height2_type": "string",
  "weight2_type": "string",
  "person1_height": "string",
  "person1_weight": "string",
  "person1_body_type": "string",
  "person1_ethnic_background": "string",
  "person1_piercings": "string",
  "person1_tattoos": "string",
  "person1_language_spoken": "array",
  "person1_circumcised": "string",
  "person1_smoking": "string",
  "person1_drinking": "string",
  "person1_looks_important": "string",
  "person1_intelligence_importance": "string",
  "person1_sexuality": "string",
  "person1_relationship_orientation": "string",
  "person2_dob": "string",
  "person2_body_hair": "string",
  "person2_height": "string",
  "person2_weight": "string",
  "person2_body_type": "string",
  "person2_ethnic_background": "string",
  "person2_piercings": "string",
  "person2_tattoos": "string",
  "person2_language_spoken": "array",
  "person2_circumcised": "string",
  "person2_smoking": "string",
  "person2_drinking": "string",
  "person2_intelligence_importance": "string",
  "person2_sexuality": "string",
  "person2_relationship_orientation": "string",
  "person2_looks_important": "string",
  "profile_image": "string"
}

// RESPONSE 200
{
  "status": 200,
  "message": "string"
}
```

---

### #35 POST `/user/upload_profile_image`
**URL:** `https://app.beatflirtevent.com/App/user/upload_profile_image`
```json
// REQUEST
{
  "profile_image": "string (filename from /upload/imageupload)",
  "profile_type": "single|couple"
}

// RESPONSE 200
{
  "status": 200,
  "message": "string"
}
```

---

### #36 POST `/user/upload_profile_video`
**URL:** `https://app.beatflirtevent.com/App/user/upload_profile_video`
```json
// REQUEST
{
  "profile_video": "string (filename from /upload/videoupload)",
  "profile_type": "single|couple"
}

// RESPONSE 200
{
  "status": 200,
  "message": "string"
}
```

---

### #37 POST `/user/delete_profile_image`
**URL:** `https://app.beatflirtevent.com/App/user/delete_profile_image`
```json
// REQUEST
{
  "image_id": "string"
}

// RESPONSE 200
{
  "status": 200,
  "message": "string"
}
```

---

### #38 POST `/user/delete_profile_video`
**URL:** `https://app.beatflirtevent.com/App/user/delete_profile_video`
```json
// REQUEST
{
  "video_id": "string"
}

// RESPONSE 200
{
  "status": 200,
  "message": "string"
}
```

---

### #39 POST `/user/edit_profile_image`
**URL:** `https://app.beatflirtevent.com/App/user/edit_profile_image`
```json
// REQUEST
{
  "image_id": "string",
  "image": "string (filename)"
}

// RESPONSE 200
{
  "status": 200,
  "message": "string"
}
```

---

### #40 POST `/user/update_set_profile_image`
**URL:** `https://app.beatflirtevent.com/App/user/update_set_profile_image`
```json
// REQUEST
{
  "image_id": "string"
}

// RESPONSE 200
{
  "status": 200,
  "message": "string"
}
```

---

### #41 POST `/user/update_password`
**URL:** `https://app.beatflirtevent.com/App/user/update_password`
```json
// REQUEST
{
  "old_password": "string",
  "password": "string"
}

// RESPONSE 200
{
  "status": 200,
  "message": "string"
}
```

---

### #42 POST `/user/update_privacy`
**URL:** `https://app.beatflirtevent.com/App/user/update_privacy`
```json
// REQUEST
{
  "show_profile_image": 0,
  "show_age": 0,
  "show_gender": 0,
  "show_location": 0,
  "show_relationship": 0,
  "show_online_status": 0,
  "show_search_result": 0,
  "show_appear_in_search_results": 0,
  "show_interests_preferences": 0,
  "show_language_preferences": 0,
  "show_activity_visit_comments_like": 0,
  "show_notification_new_message": 0,
  "show_notification_friend_request": 0,
  "show_notification_like": 0,
  "show_notification_validation": 0,
  "profile_show_everyone_or_friend": "string",
  "profile_show_countries": "string",
  "profile_show_countries_lat": "string",
  "profile_show_countries_lng": "string"
}

// RESPONSE 200
{
  "status": 200,
  "message": "string"
}
```

---

### #43 POST `/user/create_chat_room`
**URL:** `https://app.beatflirtevent.com/App/user/create_chat_room`
```json
// REQUEST
{
  "from_user": "string (user id)",
  "to_user": "string (user id)"
}

// RESPONSE 200
{
  "status": 200,
  "duration": "number"
}
```

---

### #44 POST `/user/send_chat_block`
**URL:** `https://app.beatflirtevent.com/App/user/send_chat_block`
```json
// REQUEST
{
  "sendor_id": "string (user id)",
  "recieved_id": "string (user id)",
  "status": "string"
}

// RESPONSE 200
{
  "status": 200
}
```

---

### #45 POST `/user/viewed_me`
**URL:** `https://app.beatflirtevent.com/App/user/viewed_me`
```json
// REQUEST
{
  "type": "all",
  "search_keyword": "string",
  "lat": "0",
  "lng": "0",
  "distance": 100,
  "page": 1,
  "profileTypeArray": []
}

// RESPONSE 200
{
  "status": 200,
  "data": []
}
```

---

### #46 POST `/user/who_i_viewed`
**URL:** `https://app.beatflirtevent.com/App/user/who_i_viewed`
```json
// REQUEST
{
  "type": "all",
  "search_keyword": "string",
  "lat": "0",
  "lng": "0",
  "page": 1
}

// RESPONSE 200
{
  "status": 200,
  "data": []
}
```

---

### #47 POST `/user/videos`
**URL:** `https://app.beatflirtevent.com/App/user/videos`
```json
// REQUEST
{
  "types": "all",
  "page": 1
}

// RESPONSE 200
{
  "status": 200,
  "data": []
}
```

---

### #48 POST `/user/create_profile_album`
**URL:** `https://app.beatflirtevent.com/App/user/create_profile_album`
```json
// REQUEST
{
  "album_name": "string"
}

// RESPONSE 200
{
  "status": 200,
  "message": "string"
}
```

---

### #49 POST `/user/delete_album`
**URL:** `https://app.beatflirtevent.com/App/user/delete_album`
```json
// REQUEST
{
  "album_id": "string"
}

// RESPONSE 200
{
  "status": 200,
  "message": "string"
}
```

---

### #50 POST `/user/update_profile_album`
**URL:** `https://app.beatflirtevent.com/App/user/update_profile_album`
```json
// REQUEST
{
  "album_id": "string",
  "album_name": "string"
}

// RESPONSE 200
{
  "status": 200,
  "message": "string"
}
```

---

### #51 POST `/user/get_album_details`
**URL:** `https://app.beatflirtevent.com/App/user/get_album_details`
```json
// REQUEST
{
  "album_id": "string"
}

// RESPONSE 200
{
  "status": 200,
  "data": {}
}
```

---

### #52 POST `/user/get_album_image`
**URL:** `https://app.beatflirtevent.com/App/user/get_album_image`
```json
// REQUEST
{
  "album_id": "string"
}

// RESPONSE 200
{
  "status": 200,
  "data": []
}
```

---

### #53 POST `/user/single_user_mutiple_album_image`
**URL:** `https://app.beatflirtevent.com/App/user/single_user_mutiple_album_image`
```json
// REQUEST
{
  "album_id": "string",
  "images": []
}

// RESPONSE 200
{
  "status": 200,
  "message": "string"
}
```

---

### #54 POST `/user/upload_profile_album_video`
**URL:** `https://app.beatflirtevent.com/App/user/upload_profile_album_video`
```json
// REQUEST
{
  "album_id": "string",
  "video": "string"
}

// RESPONSE 200
{
  "status": 200,
  "message": "string"
}
```

---

## 3. PROFILE APIs

---

### #55 POST `/profile/signle_user_profile`
**URL:** `https://app.beatflirtevent.com/App/profile/signle_user_profile`
```json
// REQUEST
{
  "user_id": "string"
}

// RESPONSE 200
{
  "status": 200,
  "data": {}
}
```

---

### #56 POST `/profile/signle_user_profile_image`
**URL:** `https://app.beatflirtevent.com/App/profile/signle_user_profile_image`
```json
// REQUEST
{
  "user_id": "string"
}

// RESPONSE 200
{
  "status": 200,
  "data": []
}
```

---

### #57 POST `/profile/signle_user_profile_approve_video`
**URL:** `https://app.beatflirtevent.com/App/profile/signle_user_profile_approve_video`
```json
// REQUEST
{
  "user_id": "string"
}

// RESPONSE 200
{
  "status": 200,
  "data": []
}
```

---

### #58 POST `/profile/send_friend_request`
**URL:** `https://app.beatflirtevent.com/App/profile/send_friend_request`
```json
// REQUEST
{
  "to_user": "string (user id)"
}

// RESPONSE 200
{
  "status": 200,
  "message": "string"
}
```

---

### #59 POST `/profile/send_like`
**URL:** `https://app.beatflirtevent.com/App/profile/send_like`
```json
// REQUEST
{
  "to_user": "string (user id)"
}

// RESPONSE 200
{
  "status": 200,
  "message": "string"
}
```

---

### #60 POST `/profile/send_block`
**URL:** `https://app.beatflirtevent.com/App/profile/send_block`
```json
// REQUEST
{
  "to_user": "string (user id)"
}

// RESPONSE 200
{
  "status": 200,
  "message": "string"
}
```

---

### #61 POST `/profile/user_unblock`
**URL:** `https://app.beatflirtevent.com/App/profile/user_unblock`
```json
// REQUEST
{
  "delete_id": "string (user id)"
}

// RESPONSE 200
{
  "status": 200,
  "message": "string"
}
```

---

### #62 POST `/profile/check_user_blocked`
**URL:** `https://app.beatflirtevent.com/App/profile/check_user_blocked`
```json
// REQUEST
{
  "to_user": "string (user id)"
}

// RESPONSE 200
{
  "status": 200,
  "data": {}
}
```

---

### #63 POST `/profile/send_remember`
**URL:** `https://app.beatflirtevent.com/App/profile/send_remember`
```json
// REQUEST
{
  "to_user": "string (user id)"
}

// RESPONSE 200
{
  "status": 200,
  "message": "string"
}
```

---

### #64 POST `/profile/send_notes`
**URL:** `https://app.beatflirtevent.com/App/profile/send_notes`
```json
// REQUEST
{
  "to_user": "string (user id)",
  "notes": "string"
}

// RESPONSE 200
{
  "status": 200,
  "message": "string"
}
```

---

### #65 POST `/profile/send_validate`
**URL:** `https://app.beatflirtevent.com/App/profile/send_validate`
```json
// REQUEST
{
  "to_user": "string (user id)"
}

// RESPONSE 200
{
  "status": 200,
  "message": "string"
}
```

---

### #66 POST `/profile/delete_validate`
**URL:** `https://app.beatflirtevent.com/App/profile/delete_validate`
```json
// REQUEST
{
  "validate_id": "string"
}

// RESPONSE 200
{
  "status": 200,
  "message": "string"
}
```

---

### #67 POST `/profile/view_friend_request`
**URL:** `https://app.beatflirtevent.com/App/profile/view_friend_request`
```json
// REQUEST
{
  "user_id": "string"
}

// RESPONSE 200
{
  "status": 200,
  "data": {}
}
```

---

### #68 POST `/profile/view_like_request`
**URL:** `https://app.beatflirtevent.com/App/profile/view_like_request`
```json
// REQUEST
{
  "user_id": "string"
}

// RESPONSE 200
{
  "status": 200,
  "data": {}
}
```

---

### #69 POST `/profile/view_notes_request`
**URL:** `https://app.beatflirtevent.com/App/profile/view_notes_request`
```json
// REQUEST
{
  "user_id": "string"
}

// RESPONSE 200
{
  "status": 200,
  "data": {}
}
```

---

### #70 POST `/profile/view_remember_request`
**URL:** `https://app.beatflirtevent.com/App/profile/view_remember_request`
```json
// REQUEST
{
  "user_id": "string"
}

// RESPONSE 200
{
  "status": 200,
  "data": {}
}
```

---

### #71 POST `/profile/view_validate_request`
**URL:** `https://app.beatflirtevent.com/App/profile/view_validate_request`
```json
// REQUEST
{
  "user_id": "string"
}

// RESPONSE 200
{
  "status": 200,
  "data": {}
}
```

---

### #72 POST `/profile/view_send_notes`
**URL:** `https://app.beatflirtevent.com/App/profile/view_send_notes`
```json
// REQUEST
{
  "to_user": "string (user id)"
}

// RESPONSE 200
{
  "status": 200,
  "data": {}
}
```

---

### #73 POST `/profile/who_i_viewed_insert`
**URL:** `https://app.beatflirtevent.com/App/profile/who_i_viewed_insert`
```json
// REQUEST
{
  "to_user": "string (user id)"
}

// RESPONSE 200
{
  "status": 200,
  "message": "string"
}
```

---

### #74 POST `/profile/get_album_image`
**URL:** `https://app.beatflirtevent.com/App/profile/get_album_image`
```json
// REQUEST
{
  "user_id": "string",
  "album_id": "string"
}

// RESPONSE 200
{
  "status": 200,
  "data": []
}
```

---

### #75 POST `/profile/get_all_album`
**URL:** `https://app.beatflirtevent.com/App/profile/get_all_album`
```json
// REQUEST
{
  "user_id": "string"
}

// RESPONSE 200
{
  "status": 200,
  "data": []
}
```

---

## 4. FEED APIs

---

### #76 POST `/feed/get_all_friend_request`
**URL:** `https://app.beatflirtevent.com/App/feed/get_all_friend_request`
```json
// REQUEST
{
  "type": "all|incoming|outgoing",
  "keyword": "string",
  "types": "string",
  "lat": "0",
  "lng": "0",
  "page": 1
}

// RESPONSE 200
{
  "status": 200,
  "data": []
}
```

---

### #77 POST `/feed/accept_friend_request`
**URL:** `https://app.beatflirtevent.com/App/feed/accept_friend_request`
```json
// REQUEST
{
  "request_id": "string"
}

// RESPONSE 200
{
  "status": 200,
  "message": "string"
}
```

---

### #78 GET `/feed/get_all_pending_friend_request`
**URL:** `https://app.beatflirtevent.com/App/feed/get_all_pending_friend_request`
```json
// REQUEST: No payload

// RESPONSE 200
{
  "status": 200,
  "data": []
}
```

---

### #79 POST `/feed/get_all_like_request`
**URL:** `https://app.beatflirtevent.com/App/feed/get_all_like_request`
```json
// REQUEST
{
  "type": "all",
  "page": 1
}

// RESPONSE 200
{
  "status": 200,
  "data": []
}
```

---

### #80 POST `/feed/get_all_blocked_request`
**URL:** `https://app.beatflirtevent.com/App/feed/get_all_blocked_request`
```json
// REQUEST
{
  "type": "all",
  "page": 1
}

// RESPONSE 200
{
  "status": 200,
  "data": []
}
```

---

### #81 POST `/feed/get_all_notes_request`
**URL:** `https://app.beatflirtevent.com/App/feed/get_all_notes_request`
```json
// REQUEST
{
  "type": "all",
  "page": 1
}

// RESPONSE 200
{
  "status": 200,
  "data": []
}
```

---

### #82 POST `/feed/get_all_remember_request`
**URL:** `https://app.beatflirtevent.com/App/feed/get_all_remember_request`
```json
// REQUEST
{
  "type": "all",
  "page": 1
}

// RESPONSE 200
{
  "status": 200,
  "data": []
}
```

---

### #83 POST `/feed/accept_validate_request`
**URL:** `https://app.beatflirtevent.com/App/feed/accept_validate_request`
```json
// REQUEST
{
  "request_id": "string"
}

// RESPONSE 200
{
  "status": 200,
  "message": "string"
}
```

---

### #84 POST `/feed/get_all_pending_validate_request`
**URL:** `https://app.beatflirtevent.com/App/feed/get_all_pending_validate_request`
```json
// REQUEST
{
  "type": "all",
  "page": 1
}

// RESPONSE 200
{
  "status": 200,
  "data": []
}
```

---

### #85 GET `/feed/get_all_pending_validate_request`
**URL:** `https://app.beatflirtevent.com/App/feed/get_all_pending_validate_request`
```json
// REQUEST: No payload

// RESPONSE 200
{
  "status": 200,
  "data": []
}
```

---

## 5. NOTIFICATION APIs

---

### #86 GET `/notification/all_count`
**URL:** `https://app.beatflirtevent.com/App/notification/all_count`
```json
// REQUEST: No payload

// RESPONSE 200
{
  "status": 200,
  "data": {
    "all_friend_count": 0,
    "all_validation_request_count": 0,
    "all_friend_request_count": 0,
    "all_who_i_viewed_count": 0,
    "all_likes_count": 0,
    "all_block_count": 0,
    "all_notes_count": 0,
    "all_remember_count": 0,
    "all_viewedme_count": 0,
    "all_online_user_count": 0,
    "all_event_notification_count": 0,
    "all_blaster_notification_count": 0,
    "all_speed_date_count": 0,
    "all_video_count": 0
  }
}
```

---

### #87 POST `/notification/get_all_short_notification`
**URL:** `https://app.beatflirtevent.com/App/notification/get_all_short_notification`
```json
// REQUEST
{
  "notification_type": "short|all"
}

// RESPONSE 200
{
  "status": 200,
  "data": [],
  "notification_count": 0,
  "all_notification_count": 0
}
```

---

### #88 GET `/notification/update_event_count`
**URL:** `https://app.beatflirtevent.com/App/notification/update_event_count`
```json
// REQUEST: No payload

// RESPONSE 200
{
  "status": 200,
  "data": {}
}
```

---

## 6. ONLINE / DISCOVERY APIs

---

### #89 POST `/online/get_all_new_user`
**URL:** `https://app.beatflirtevent.com/App/online/get_all_new_user`
```json
// REQUEST
{
  "type": "all",
  "search_keyword": "string",
  "lat": "0",
  "lng": "0",
  "distance": 100,
  "page": 1,
  "profileTypeArray": [],
  "keyword": "string",
  "city": "string"
}

// RESPONSE 200
{
  "status": 200,
  "data": [],
  "total_user_count": 0
}
```

---

### #90 POST `/online/get_all_search_user`
**URL:** `https://app.beatflirtevent.com/App/online/get_all_search_user`
```json
// REQUEST
{
  "search_keyword": "string",
  "lat": "0",
  "lng": "0",
  "profileTypeArray": []
}

// RESPONSE 200
{
  "status": 200,
  "data": []
}
```

---

### #91 POST `/online/get_all_online_user`
**URL:** `https://app.beatflirtevent.com/App/online/get_all_online_user`
```json
// REQUEST
{
  "type": "all",
  "search_keyword": "string",
  "lat": "0",
  "lng": "0",
  "page": 1,
  "profileTypeArray": []
}

// RESPONSE 200
{
  "status": 200,
  "data": []
}
```

---

## 7. MEMBERSHIP APIs

---

### #92 GET `/membership/get_all_membership`
**URL:** `https://app.beatflirtevent.com/App/membership/get_all_membership`
```json
// REQUEST: No payload

// RESPONSE 200
{
  "status": 200,
  "data": [],
  "membership_discount_price": "string"
}
```

---

### #93 GET `/membership/get_user_membership_plan`
**URL:** `https://app.beatflirtevent.com/App/membership/get_user_membership_plan`
```json
// REQUEST: No payload

// RESPONSE 200
{
  "status": "200",
  "data": {},
  "membership_expire": "string",
  "membership_id": "number"
}
```

---

### #94 GET `/membership/check_username_membership/{username}`
**URL:** `https://app.beatflirtevent.com/App/membership/check_username_membership/{username}`
```json
// REQUEST: No payload (username is in URL path)

// RESPONSE 200
{
  "status": 200,
  "data": {}
}
```

---

### #95 GET `/membership/check_single_username_membership/{username}`
**URL:** `https://app.beatflirtevent.com/App/membership/check_single_username_membership/{username}`
```json
// REQUEST: No payload (username is in URL path)

// RESPONSE 200
{
  "status": 200,
  "data": {}
}
```

---

### #96 GET `/membership/check_couple_username_membership/{username}`
**URL:** `https://app.beatflirtevent.com/App/membership/check_couple_username_membership/{username}`
```json
// REQUEST: No payload (username is in URL path)

// RESPONSE 200
{
  "status": 200,
  "data": {}
}
```

---

## 8. PAYMENT APIs

---

### #97 POST `/payment/membership_process_payment`
**URL:** `https://app.beatflirtevent.com/App/payment/membership_process_payment`
```json
// REQUEST
{
  "paymentNonce": "string",
  "amount": "10.00"
}

// RESPONSE 200
{
  "status": 200,
  "message": "string"
}
```

---

### #98 POST `/payment/book_event`
**URL:** `https://app.beatflirtevent.com/App/payment/book_event`
```json
// REQUEST
{
  "event_id": "string",
  "payment_nonce": "string",
  "amount": "string",
  "ticket_count": "number",
  "full_name": "string",
  "username": "string",
  "email": "string",
  "mobile": "string",
  "id_proof": "string",
  "full_name1": "string",
  "username1": "string",
  "email1": "string",
  "mobile1": "string",
  "id_proof1": "string"
}

// RESPONSE 200
{
  "status": 200,
  "message": "string",
  "transaction_id": "string"
}

// RESPONSE 4041 (Payment Failed)
{
  "status": 4041,
  "transaction_id": "string"
}
```

---

### #99 POST `/payment/getTransactionDetails`
**URL:** `https://app.beatflirtevent.com/App/payment/getTransactionDetails`
```json
// REQUEST
{
  "transaction_id": "string"
}

// RESPONSE 200
{
  "status": 200,
  "data": {}
}
```

---

### #100 POST `/payment/remaining_partial_payment`
**URL:** `https://app.beatflirtevent.com/App/payment/remaining_partial_payment`
```json
// REQUEST
{
  "paymentNonce": "string",
  "amount": "string",
  "transaction_id": "string"
}

// RESPONSE 200
{
  "status": 200,
  "message": "string"
}
```

---

## 9. EVENTS APIs

---

### #101 POST `/events/get_all_events`
**URL:** `https://app.beatflirtevent.com/App/events/get_all_events`
```json
// REQUEST
{
  "type": "all",
  "lat": "0",
  "lng": "0",
  "page": 1
}

// RESPONSE 200
{
  "status": 200,
  "data": []
}
```

---

### #102 POST `/events/get_single_events`
**URL:** `https://app.beatflirtevent.com/App/events/get_single_events`
```json
// REQUEST
{
  "event_id": "string"
}

// RESPONSE 200
{
  "status": 200,
  "data": {}
}
```

---

### #103 POST `/events/get_all_event_book_user`
**URL:** `https://app.beatflirtevent.com/App/events/get_all_event_book_user`
```json
// REQUEST
{
  "event_id": "string",
  "profile_type_couple": "string",
  "profile_type_male": "string",
  "profile_type_female": "string",
  "profile_type_transgender": "string",
  "profile_type_birthday": "string"
}

// RESPONSE 200
{
  "status": 200,
  "data": []
}
```

---

### #104 POST `/events/get_single_ticket_booking`
**URL:** `https://app.beatflirtevent.com/App/events/get_single_ticket_booking`
```json
// REQUEST
{
  "booking_id": "string"
}

// RESPONSE 200
{
  "status": 200,
  "data": {}
}
```

---

### #105 POST `/events/check_promo`
**URL:** `https://app.beatflirtevent.com/App/events/check_promo`
```json
// REQUEST
{
  "promo_code": "string"
}

// RESPONSE 200
{
  "status": 200,
  "data": {}
}
```

---

### #106 GET `/events/get_payment_type`
**URL:** `https://app.beatflirtevent.com/App/events/get_payment_type`
```json
// REQUEST: No payload

// RESPONSE 200
{
  "status": 200,
  "data": []
}
```

---

### #107 POST `/events/get_all_notification`
**URL:** `https://app.beatflirtevent.com/App/events/get_all_notification`
```json
// REQUEST
{
  "type": "all"
}

// RESPONSE 200
{
  "status": 200,
  "data": []
}
```

---

## 10. PAY PER CLICK / CHOCOLATE FACTORY APIs

---

### #108 POST `/payperclick/upload_profile_image`
**URL:** `https://app.beatflirtevent.com/App/payperclick/upload_profile_image`
```json
// REQUEST
{
  "image": "string (file)",
  "price": "string"
}

// RESPONSE 200
{
  "status": 200,
  "message": "string"
}
```

---

### #109 POST `/payperclick/upload_profile_video`
**URL:** `https://app.beatflirtevent.com/App/payperclick/upload_profile_video`
```json
// REQUEST
{
  "video": "string (file)",
  "price": "string"
}

// RESPONSE 200
{
  "status": 200,
  "message": "string"
}
```

---

### #110 POST `/payperclick/delete_profile_image`
**URL:** `https://app.beatflirtevent.com/App/payperclick/delete_profile_image`
```json
// REQUEST
{
  "image_id": "string"
}

// RESPONSE 200
{
  "status": 200,
  "message": "string"
}
```

---

### #111 POST `/payperclick/delete_profile_video`
**URL:** `https://app.beatflirtevent.com/App/payperclick/delete_profile_video`
```json
// REQUEST
{
  "video_id": "string"
}

// RESPONSE 200
{
  "status": 200,
  "message": "string"
}
```

---

### #112 POST `/payperclick/edit_profile_image`
**URL:** `https://app.beatflirtevent.com/App/payperclick/edit_profile_image`
```json
// REQUEST
{
  "image_id": "string",
  "price": "string"
}

// RESPONSE 200
{
  "status": 200,
  "message": "string"
}
```

---

### #113 POST `/payperclick/get_all_pay_per_price`
**URL:** `https://app.beatflirtevent.com/App/payperclick/get_all_pay_per_price`
```json
// REQUEST
{
  "type": "all",
  "page": 1
}

// RESPONSE 200
{
  "status": 200,
  "data": []
}
```

---

### #114 POST `/payperclick/save_pay_per_image_payment`
**URL:** `https://app.beatflirtevent.com/App/payperclick/save_pay_per_image_payment`
```json
// REQUEST
{
  "pay_per_id": "string",
  "paymentNonce": "string",
  "amount": "string"
}

// RESPONSE 200
{
  "status": 200,
  "message": "string",
  "transaction_id": "string"
}

// RESPONSE 4041
{
  "status": 4041,
  "transaction_id": "string"
}
```

---

### #115 POST `/payperclick/save_pay_per_video_payment`
**URL:** `https://app.beatflirtevent.com/App/payperclick/save_pay_per_video_payment`
```json
// REQUEST
{
  "pay_per_id": "string",
  "paymentNonce": "string",
  "amount": "string"
}

// RESPONSE 200
{
  "status": 200,
  "message": "string",
  "transaction_id": "string"
}

// RESPONSE 4041
{
  "status": 4041,
  "transaction_id": "string"
}
```

---

### #116 POST `/payperclick/show_image_all_payment`
**URL:** `https://app.beatflirtevent.com/App/payperclick/show_image_all_payment`
```json
// REQUEST
{
  "image_id": "string"
}

// RESPONSE 200
{
  "status": 200,
  "data": []
}
```

---

### #117 POST `/payperclick/show_video_all_payment`
**URL:** `https://app.beatflirtevent.com/App/payperclick/show_video_all_payment`
```json
// REQUEST
{
  "video_id": "string"
}

// RESPONSE 200
{
  "status": 200,
  "data": []
}
```

---

### #118 POST `/payperclick/pay_per_user_approve_image`
**URL:** `https://app.beatflirtevent.com/App/payperclick/pay_per_user_approve_image`
```json
// REQUEST
{
  "pay_per_id": "string"
}

// RESPONSE 200
{
  "status": 200,
  "data": {}
}
```

---

### #119 POST `/payperclick/pay_per_user_approve_video`
**URL:** `https://app.beatflirtevent.com/App/payperclick/pay_per_user_approve_video`
```json
// REQUEST
{
  "pay_per_id": "string"
}

// RESPONSE 200
{
  "status": 200,
  "data": {}
}
```

---

### #120 POST `/payperclick/signle_user_profile_approve_image`
**URL:** `https://app.beatflirtevent.com/App/payperclick/signle_user_profile_approve_image`
```json
// REQUEST
{
  "user_id": "string"
}

// RESPONSE 200
{
  "status": 200,
  "data": []
}
```

---

### #121 POST `/payperclick/signle_user_profile_approve_video`
**URL:** `https://app.beatflirtevent.com/App/payperclick/signle_user_profile_approve_video`
```json
// REQUEST
{
  "user_id": "string"
}

// RESPONSE 200
{
  "status": 200,
  "data": []
}
```

---

### #122 POST `/payperclick/signle_user_profile_pending_image`
**URL:** `https://app.beatflirtevent.com/App/payperclick/signle_user_profile_pending_image`
```json
// REQUEST
{
  "user_id": "string"
}

// RESPONSE 200
{
  "status": 200,
  "data": []
}
```

---

### #123 POST `/payperclick/signle_user_profile_pending_video`
**URL:** `https://app.beatflirtevent.com/App/payperclick/signle_user_profile_pending_video`
```json
// REQUEST
{
  "user_id": "string"
}

// RESPONSE 200
{
  "status": 200,
  "data": []
}
```

---

### #124 POST `/payperclick/save_chocolate_data`
**URL:** `https://app.beatflirtevent.com/App/payperclick/save_chocolate_data`
```json
// REQUEST
{
  "bbc_type": "string",
  "preferences": "array",
  "profile_control": "array",
  "state_of_residence": "string",
  "contact_number": "string",
  "updated_email": "string",
  "screen_name": "string",
  "life_style_nickname": "string",
  "life_style_website": "string",
  "age": "number",
  "height_inch": "string",
  "height_feet": "string",
  "weight": "string",
  "self_description": "string",
  "face_picture": "string (filename)",
  "shirtless_picture": "string (filename)",
  "full_body_picture": "string (filename)",
  "validation_picture": "string (filename)",
  "lat": "number",
  "lng": "number",
  "city_name": "string"
}

// RESPONSE 200
{
  "status": 200,
  "message": "string"
}
```

---

### #125 POST `/payperclick/update_chocolate_data`
**URL:** `https://app.beatflirtevent.com/App/payperclick/update_chocolate_data`
```json
// REQUEST — same as #124 with additional "id" field

// RESPONSE 200
{
  "status": 200,
  "message": "string"
}
```

---

### #126 POST `/payperclick/get_all_chocolate_factory_data`
**URL:** `https://app.beatflirtevent.com/App/payperclick/get_all_chocolate_factory_data`
```json
// REQUEST
{
  "type": "all",
  "page": 1
}

// RESPONSE 200
{
  "status": 200,
  "data": []
}
```

---

### #127 POST `/payperclick/get_chocolate_factory_data`
**URL:** `https://app.beatflirtevent.com/App/payperclick/get_chocolate_factory_data`
```json
// REQUEST
{
  "user_id": "string"
}

// RESPONSE 200
{
  "status": 200,
  "data": {}
}
```

---

### #128 POST `/payperclick/get_single_chocolate_factory`
**URL:** `https://app.beatflirtevent.com/App/payperclick/get_single_chocolate_factory`
```json
// REQUEST
{
  "id": "string"
}

// RESPONSE 200
{
  "status": 200,
  "data": {}
}
```

---

### #129 GET `/payperclick/check_chocolate_factory_popup`
**URL:** `https://app.beatflirtevent.com/App/payperclick/check_chocolate_factory_popup`
```json
// REQUEST: No payload

// RESPONSE 200
{
  "status": 200,
  "data": {}
}
```

---

### #130 GET `/payperclick/check_chocolate_factory_post`
**URL:** `https://app.beatflirtevent.com/App/payperclick/check_chocolate_factory_post`
```json
// REQUEST: No payload

// RESPONSE 200
{
  "status": 200,
  "data": {}
}
```

---

### #131 POST `/payperclick/save_review`
**URL:** `https://app.beatflirtevent.com/App/payperclick/save_review`
```json
// REQUEST
{
  "pay_per_id": "string",
  "rating": "number",
  "review": "string"
}

// RESPONSE 200
{
  "status": 200,
  "message": "string"
}
```

---

### #132 POST `/payperclick/get_all_review`
**URL:** `https://app.beatflirtevent.com/App/payperclick/get_all_review`
```json
// REQUEST
{
  "pay_per_id": "string"
}

// RESPONSE 200
{
  "status": 200,
  "data": []
}
```

---

### #133 POST `/payperclick/save_feedback`
**URL:** `https://app.beatflirtevent.com/App/payperclick/save_feedback`
```json
// REQUEST
{
  "feedback": "string",
  "rating": "number"
}

// RESPONSE 200
{
  "status": 200,
  "message": "string"
}
```

---

### #134 POST `/payperclick/add_calender_data`
**URL:** `https://app.beatflirtevent.com/App/payperclick/add_calender_data`
```json
// REQUEST
{
  "date": "string",
  "start_time": "string",
  "end_time": "string",
  "title": "string",
  "description": "string"
}

// RESPONSE 200
{
  "status": 200,
  "message": "string"
}
```

---

### #135 POST `/payperclick/get_calender_details`
**URL:** `https://app.beatflirtevent.com/App/payperclick/get_calender_details`
```json
// REQUEST
{
  "date": "string"
}

// RESPONSE 200
{
  "status": 200,
  "data": []
}
```

---

### #136 POST `/payperclick/get_user_calender_details`
**URL:** `https://app.beatflirtevent.com/App/payperclick/get_user_calender_details`
```json
// REQUEST
{
  "user_id": "string"
}

// RESPONSE 200
{
  "status": 200,
  "data": []
}
```

---

### #137 POST `/payperclick/remove_calender_details`
**URL:** `https://app.beatflirtevent.com/App/payperclick/remove_calender_details`
```json
// REQUEST
{
  "calender_id": "string"
}

// RESPONSE 200
{
  "status": 200,
  "message": "string"
}
```

---

## 11. LOCATION APIs

---

### #138 POST `/location/update_location`
**URL:** `https://app.beatflirtevent.com/App/location/update_location`
```json
// REQUEST
{
  "distance": "number",
  "lat": "number",
  "lng": "number",
  "city_name": "string",
  "place_id": "string",
  "map_url": "string",
  "formatted_address": "string",
  "lat_1": "number",
  "lng_1": "number",
  "city_name_1": "string",
  "place_id_1": "string",
  "map_url_1": "string",
  "formatted_address_1": "string"
}

// RESPONSE 200
{
  "status": 200,
  "message": "string"
}
```

---

### #139 POST `/location/get_all_speed_data`
**URL:** `https://app.beatflirtevent.com/App/location/get_all_speed_data`
```json
// REQUEST
{
  "user_type": "all|me|other",
  "search_keyword": "string",
  "lat": "0",
  "lng": "0",
  "city": "string",
  "distance": 100,
  "page": 1,
  "profileTypeArray": [],
  "keyword": "string"
}

// RESPONSE 200
{
  "status": 200,
  "data": []
}
```

---

### #140 POST `/location/save_speed_data`
**URL:** `https://app.beatflirtevent.com/App/location/save_speed_data`
```json
// REQUEST
{
  "couple_male_female_swingers": 0,
  "couple_female_female_swingers": 0,
  "couple_male_male_swingers": 0,
  "couple_male_swingers": 0,
  "couple_female_swingers": 0,
  "couple_transgender_swingers": 0,
  "type": "private|public|virtual",
  "select_date": "string",
  "lat": "number",
  "lng": "number",
  "location": "string",
  "details": "string",
  "start_time_hours": "string",
  "start_time_minuts": "string"
}

// RESPONSE 200
{
  "status": 200,
  "message": "string"
}
```

---

### #141 POST `/location/delete_my_speed_date`
**URL:** `https://app.beatflirtevent.com/App/location/delete_my_speed_date`
```json
// REQUEST
{
  "speed_date_id": "string"
}

// RESPONSE 200
{
  "status": 200,
  "message": "string"
}
```

---

### #142 POST `/location/get_all_validation_data`
**URL:** `https://app.beatflirtevent.com/App/location/get_all_validation_data`
```json
// REQUEST
{
  "type": "all",
  "search_keyword": "string",
  "lat": "0",
  "lng": "0",
  "page": 1
}

// RESPONSE 200
{
  "status": 200,
  "data": []
}
```

---

## 12. UPLOAD APIs

---

### #143 POST `/upload/imageupload`
**URL:** `https://app.beatflirtevent.com/App/upload/imageupload`
```json
// REQUEST — FormData (multipart/form-data)
{
  "file": "<image file>"
}

// RESPONSE 200
{
  "status": 200,
  "message": "string",
  "data": "string (filename)"
}
```

---

### #144 POST `/upload/imageuploadMultiple`
**URL:** `https://app.beatflirtevent.com/App/upload/imageuploadMultiple`
```json
// REQUEST — FormData (multipart/form-data)
{
  "files": "<multiple image files>"
}

// RESPONSE 200
{
  "status": 200,
  "message": "string",
  "data": {
    "file_name": "string",
    "length": "number"
  }
}
```

---

### #145 POST `/upload/videoupload`
**URL:** `https://app.beatflirtevent.com/App/upload/videoupload`
```json
// REQUEST — FormData (multipart/form-data)
{
  "file": "<video file>"
}

// RESPONSE 200
{
  "status": 200,
  "message": "string",
  "data": "string (filename)"
}
```

---

## 13. AGORA (Video Calling) API

---

### #146 POST `/agora/generateRTCToken`
**URL:** `https://app.beatflirtevent.com/App/agora/generateRTCToken`
```json
// REQUEST
{
  "channelName": "string",
  "uid": "string"
}

// RESPONSE 200
{
  "status": true,
  "token": "string",
  "channelName": "string",
  "uid": "string",
  "appId": "string"
}
```

**Agora Video Call URL:**  
`https://beatflirtevent.com/agora_video/?appid={appId}&channel={channelName}&token={token}&user_name={userName}&return_url={returnUrl}`

---

## 14. CHAT REST APIs (Node.js Server)

**Base URL:** `https://node.technoderivation.com:3301`

---

### #147 POST `user/login`
**URL:** `https://node.technoderivation.com:3301/user/login`
```json
// REQUEST — URLSearchParams
username=string
Access-Token=string
user=string

// RESPONSE
{ "user session data" }
```

---

### #148 POST `user/allusers`
**URL:** `https://node.technoderivation.com:3301/user/allusers`
```json
// REQUEST — URLSearchParams
username=string
Access-Token=string
user=string

// RESPONSE
{ "users list" }
```

---

### #149 POST `messages/getAllMessages`
**URL:** `https://node.technoderivation.com:3301/messages/getAllMessages`
```json
// REQUEST — URLSearchParams
id=string (chatapp_user_id)
cookie=string (chatapp_cookie)
user1=string
user2=string

// RESPONSE
{ "messages array" }
```

---

### #150 POST `user/logout`
**URL:** `https://node.technoderivation.com:3301/user/logout`
```json
// REQUEST — URLSearchParams
id=string (chatapp_user_id)
cookie=string (chatapp_cookie)

// RESPONSE
{ "logout confirmation" }
```

---

## 15. SOCKET.IO EVENTS

**URL:** `https://node.technoderivation.com:3301/`  
**Transport:** WebSocket / Polling

### Client → Server Events

| # | Event | Payload |
|---|-------|---------|
| 151 | `login` | `{ userId: "string" }` |
| 152 | `join` | `"room string"` |
| 153 | `message` | `{ to: "string", message: "string" }` |
| 154 | `call-user` | `{ from: "email", to: "email", live_token, live_channelName, live_uid, live_appId }` |
| 155 | `accept-call` | `{ from: "email", to: "email" }` |
| 156 | `reject-call` | `{ from: "email", to: "email" }` |
| 157 | `call-ended` | `{ from: "email", to: "email" }` |
| 158 | `register` | `{ userId: "string" }` |

### Server → Client Events

| # | Event | Payload |
|---|-------|---------|
| 159 | `connect` | `{ }` |
| 160 | `incoming-call` | `{ from: "email", live_token, live_channelName, live_uid, live_appId }` |
| 161 | `new message` | `{ from: "string", message: "string" }` |

---

## 16. EXTERNAL APIs

---

### #162 GET `https://ipapi.co/json/`
```json
// REQUEST: No payload (no auth headers)

// RESPONSE 200
{
  "ip": "string",
  "city": "string",
  "region": "string",
  "country": "string",
  "country_calling_code": "string",
  "latitude": "number",
  "longitude": "number"
}
```

---

### #163 POST `https://crm.technoderivation.com/api/App/admin/user/add_beatflirt_event_newsletter`
```json
// REQUEST (no auth headers needed)
{
  "email": "string"
}

// RESPONSE 200
{
  "status": "success",
  "message": "string"
}
```

---

### #164 POST `https://crm.technoderivation.com/api/App/admin/user/add_beatflirt_event_query`
```json
// REQUEST (no auth headers needed)
{
  "name": "string",
  "email": "string",
  "coutry_code": "+1",
  "phone": "string",
  "message": "string"
}

// RESPONSE 200
{
  "status": "success",
  "message": "string"
}
```

---

## TOTAL: 164 APIs

| Category | Count |
|----------|-------|
| Auth | 14 |
| User | 40 |
| Profile | 21 |
| Feed | 10 |
| Notification | 3 |
| Online/Discovery | 3 |
| Membership | 5 |
| Payment | 4 |
| Events | 7 |
| Pay Per Click | 30 |
| Location | 5 |
| Upload | 3 |
| Agora | 1 |
| Chat REST | 4 |
| Socket.IO Events | 11 |
| External | 3 |
| **TOTAL** | **164** |
