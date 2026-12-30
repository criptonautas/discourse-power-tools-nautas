import type Owner from "@ember/owner";
import { ajax } from "discourse/lib/ajax";
import getURL from "discourse/lib/get-url";
import type SiteSettingsService from "discourse/services/site-settings";

interface EventSignupSiteSettings {
  jtech_enabled: boolean;
  nautas_event_signup_topic: string | number;
}

// The button in our emails logs the person in (or registers them) and comes
// back to /?vivo=TOPIC_ID; this marks them as going and opens the event.
export default {
  name: "nautas-event-signup",

  async initialize(container: Owner) {
    const topicId = new URLSearchParams(window.location.search).get("vivo");
    const siteSettings = container.lookup(
      "service:site-settings"
    ) as SiteSettingsService & EventSignupSiteSettings;

    // Only the chosen topic: otherwise any link in a post could sign readers up.
    if (
      !topicId ||
      !siteSettings.jtech_enabled ||
      topicId !== String(siteSettings.nautas_event_signup_topic) ||
      !container.lookup("service:current-user")
    ) {
      return;
    }

    try {
      // An event always lives in its topic's first post and goes by its id.
      const { id } = await ajax(`/posts/by_number/${topicId}/1.json`);
      await ajax(`/discourse-post-event/events/${id}/invitees.json`, {
        type: "POST",
        data: { invitee: { status: "going" } },
      });
    } catch {
      // Full, over or not visible: the event's own page says so.
    }

    window.location.replace(getURL(`/t/${topicId}`));
  },
};
