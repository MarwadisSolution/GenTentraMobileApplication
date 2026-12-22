# Politician profile editing from Settings

## Backend change

Add a nullable `politicianId` to `data` in `GET /api/v1/profile/me` and to the
OpenAPI schema for that response. Resolve it from the authenticated account
on the server. Use the linked politician record's primary key.

For example, if user 93 owns politician 37, the response can include these
fields alongside the existing profile fields.

```json
{
  "success": true,
  "data": {
    "role": "ROLE_POLITICIAN",
    "politicianId": 37
  }
}
```

Return `politicianId: null` if there is no active link. Check that the affected
account actually has a linked politician record. An account ID, a user UUID,
and a display name cannot identify a politician record by themselves.

## Editor flow

1. Settings reads the current account from `GET /api/v1/profile/me`. A positive
   `politicianId` selects the editor. An explicit null revokes a previous link.
2. The app loads `GET /api/v1/profile/politicians/37/full` and expects
   `data.politician.id` to equal 37 and `data.journeys` to be an array.
   Return an empty array for a politician with no journeys.
3. Before saving Info, Description, or Journey, the app rechecks the account.
   The server must independently verify ownership on
   `PATCH /api/v1/profile/politicians/37/save-all`. Reject a request from  
   another politician with HTTP 403, even if both accounts have the same role.
4. After saving, the app reloads the full record. A change should persist
   across closing and reopening Settings.

The app also accepts an explicit `politicianId` from phone login or token
refresh when the profile response omits that field. Returning it on
`/profile/me` lets existing sessions open the editor without signing in again.
