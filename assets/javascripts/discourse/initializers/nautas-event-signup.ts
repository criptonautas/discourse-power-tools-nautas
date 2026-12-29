import type Owner from "@ember/owner";
import { ajax } from "discourse/lib/ajax";
import getURL from "discourse/lib/get-url";
import type SiteSettingsService from "discourse/services/site-settings";

interface EventSignupSiteSettings {
  jtech_enabled: boolean;
  nautas_event_signup_post_ids: string;
}

// The button in our emails logs the person in (or registers them) and comes
// back to /?vivo=POST_ID; this marks them as going and opens the event.
export default {
  name: "nautas-event-signup",

  async initialize(container: Owner) {
    const postId = new URLSearchParams(window.location.search).get("vivo");
    const siteSettings = container.lookup(
      "service:site-settings"
    ) as SiteSettingsService & EventSignupSiteSettings;

    // Only listed events: otherwise any link in a post could sign readers up.
    if (
      !postId ||
      !siteSettings.jtech_enabled ||
      !(siteSettings.nautas_event_signup_post_ids || "")
        .split("|")
        .includes(postId) ||
      !container.lookup("service:current-user")
    ) {
      return;
    }

    try {
      await ajax(`/discourse-post-event/events/${postId}/invitees.json`, {
        type: "POST",
        data: { invitee: { status: "going" } },
      });
    } catch {
      // Full, over or not visible: the event's own page says so.
    }

    window.location.replace(getURL(`/p/${postId}`));
  },
};
