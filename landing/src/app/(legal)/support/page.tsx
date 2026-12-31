import type { Metadata } from "next";
import Navbar from "@/components/Navbar";
import Footer from "@/components/Footer";
import { getDictionary } from "@/i18n/dictionaries";

export const metadata: Metadata = {
  title: "Support — Lorescape",
  description:
    "Contact Lorescape support, or find answers about recording trips, photo backup and stories.",
  alternates: { canonical: "/support" },
};

export default function SupportPage() {
  const d = getDictionary("en");
  return (
    <>
      <Navbar d={d} homeHref="/en" />
      <main>
        <article className="legal">
          <header>
            <h1>Support</h1>
            <p>
              Write to{" "}
              <a href="mailto:support@lorescape.app">support@lorescape.app</a>.
              We usually reply within 24–48 hours.
            </p>
          </header>

          <h2>How do I record a place?</h2>
          <p>
            Tap <strong>Record this place</strong> on the home screen. Take a
            photo, or just tap <strong>Done</strong>. The place is added to your
            current trip.
          </p>

          <h2>Can I add places after the trip?</h2>
          <p>
            Yes. In the camera, open your album and pick photos. They are
            grouped by when they were taken, and you choose which groups to add.
            On Android the system photo picker removes the location from photos,
            so you may need to name the places yourself.
          </p>

          <h2>Where are my photos stored?</h2>
          <p>
            The originals stay on your phone. If you sign in, compressed copies
            of the photos you keep are backed up to your account. If you
            don&apos;t sign in, nothing is uploaded and deleting the App deletes
            your records.
          </p>

          <h2>Why aren&apos;t my photos backing up?</h2>
          <p>
            By default photos are uploaded only on Wi-Fi. You can change this in{" "}
            <strong>Me</strong> &gt; <strong>Account &amp; backup</strong>.
            Photos you left out aren&apos;t uploaded.
          </p>

          <h2>Why can&apos;t I hear the story?</h2>
          <p>
            Check that your phone isn&apos;t on silent and the volume is up.
            Creating a new story also needs an internet connection.
          </p>

          <h2>Are the stories accurate?</h2>
          <p>
            Stories are written by AI from public sources such as Wikipedia, and
            the sources are listed. AI can still get things wrong. If you spot a
            mistake, please tell us.
          </p>

          <h2>Is my location being tracked?</h2>
          <p>
            No. The App reads your location while you are using it, to find the
            place you are at and stories nearby. It does not track you in the
            background.
          </p>

          <h2>How do I delete my account and data?</h2>
          <p>
            Open <strong>Me</strong> &gt; <strong>Account &amp; backup</strong>{" "}
            &gt; <strong>Delete account</strong> and submit the request form. If
            you aren&apos;t signed in, it is under{" "}
            <strong>About &amp; privacy</strong>. We process requests within 30
            days. You can also email us.
          </p>
        </article>
      </main>
      <Footer d={d} homeHref="/en" />
    </>
  );
}
