import { apiInitializer } from "discourse/lib/api";
import HeaderCreateTopic from "../components/header-create-topic";

export default apiInitializer((api) => {
  if (!settings.header_create_topic_button) {
    return;
  }

  api.headerIcons.add("moaclab-create-topic", HeaderCreateTopic, {
    before: "search",
  });
});
