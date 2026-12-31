import type { Metadata } from "next";
import Navbar from "@/components/Navbar";
import Footer from "@/components/Footer";
import { getDictionary } from "@/i18n/dictionaries";

export const metadata: Metadata = {
  title: "Privacy Policy — Lorescape",
  description:
    "How Lorescape collects, uses, and protects your information, including the places, photos and notes you record.",
  alternates: { canonical: "/privacy" },
};

export default function PrivacyPage() {
  const d = getDictionary("en");
  return (
    <>
      <Navbar d={d} homeHref="/en" />
      <main>
        <article className="legal">
          <header>
            <h1>
              Privacy Policy
            </h1>
            <p>
              Last Updated: 2026-12-31
            </p>
          </header>

          <p>
            <strong>Lorescape</strong> (&quot;the App&quot;) values your privacy.
            This Privacy Policy explains how we collect, use, disclose, and
            store your information.
          </p>

          <h2>1. Information We Collect</h2>
          <p>
            To record your trips and tell stories about places, we may collect the
            following types of information:
          </p>
          <ul>
            <li>
              <strong>Location Data</strong>
              <ul>
                <li>
                  We request access to your precise location (GPS coordinates)
                  when you record a place or look for stories nearby.
                </li>
                <li>
                  <strong>Purpose</strong>: Used to find the name of the place
                  you are at, to show nearby places, and to draw your trip on a
                  map.
                </li>
                <li>
                  <strong>Storage</strong>: Location data is processed locally
                  or sent to the server for real-time queries only while the
                  App is in use. We <strong>do not</strong> keep a log of your
                  device&apos;s GPS positions, nor do we track your location in
                  the background. Each place you record is stored together with{" "}
                  <strong>its own coordinates</strong> (or the spot you were
                  at, if you named the place yourself). If you are signed in,
                  this is backed up to our servers — see &quot;Cloud Backup
                  &amp; Sync&quot; below.
                </li>
              </ul>
            </li>
            <li>
              <strong>Places, Photos and Notes</strong>
              <ul>
                <li>
                  We store what you record: places, the time you were there,
                  photos you take in the App or choose from your album, your
                  notes, your trips, and the stories you listened to.
                </li>
                <li>
                  The App uses the camera only while the camera screen is open,
                  and sees only the album photos you pick. When you add photos
                  from your album, it reads the time and location saved in them
                  to group them by place.
                </li>
                <li>
                  Choosing the sharper photos happens{" "}
                  <strong>on your device</strong>. Photos and notes are never
                  sent to AI services.
                </li>
              </ul>
            </li>
            <li>
              <strong>Device Information</strong>
              <ul>
                <li>
                  We collect technical data related to your device, such as
                  device model, OS version, language settings, and unique
                  device identifiers (non-personally identifiable).
                </li>
                <li>
                  <strong>Purpose</strong>: Used to improve App stability, fix
                  bugs (Crash Logs), and optimize user experience.
                </li>
              </ul>
            </li>
          </ul>

          <h2>2. Cloud Backup &amp; Sync</h2>
          <p>
            <strong>If you are signed in</strong>, your places, notes, trips,
            stories and the photos you keep are backed up to our servers
            automatically, so they survive reinstalling the App and follow you
            to a new device. By default, photos are uploaded only on Wi-Fi.
          </p>
          <p>
            <strong>If you are not signed in</strong>, none of this leaves your
            device. Your records are stored locally and are lost if you delete
            the App.
          </p>
          <ul>
            <li>
              <strong>What is uploaded</strong>: for each place, its name,
              address, coordinates, time and your note; for each story, the
              landmark, its text, cover image URL and language; for each trip,
              its name and dates; and a compressed copy of each photo you keep,
              with embedded data such as GPS location removed.
            </li>
            <li>
              <strong>What is not uploaded</strong>: original photos, photos
              you left out before they were backed up, and any trail of your
              device&apos;s GPS positions. If you leave out a photo after it was
              backed up, the copy is removed when you delete that place.
            </li>
            <li>
              <strong>Access</strong>: records and photos are protected so that
              an account can only ever read and write its own data.
            </li>
          </ul>

          <h2>3. AI Technology &amp; Data Processing</h2>
          <p>
            The App utilizes advanced Artificial Intelligence technologies
            (e.g., OpenAI GPT or Google Gemini) to generate stories.
          </p>
          <ul>
            <li>
              <strong>Data Transmission</strong>: When you ask for a story,
              metadata related to the landmark (e.g., name, location tags) is
              sent to third-party AI service providers to generate the text.
            </li>
            <li>
              <strong>Privacy Protection</strong>: Data sent to AI services{" "}
              <strong>does not include</strong> your personally identifiable
              information (PII). We ensure that third-party providers do not
              use this data to train their models.
            </li>
          </ul>

          <h2>4. Third-Party Services &amp; Data Sharing</h2>
          <p>
            We do not share your personal data with third parties, except in
            the following cases:
          </p>
          <ul>
            <li>
              <strong>Service Providers</strong>: We use third-party cloud
              services (e.g., database hosting, AI APIs) to operate the App.
              These providers only access necessary data to perform specific
              tasks.
            </li>
            <li>
              <strong>Legal Requirements</strong>: We may disclose your
              information if required by law, legal process, litigation, or
              requests from public and governmental authorities.
            </li>
          </ul>

          <h2>5. Data Security &amp; Retention</h2>
          <ul>
            <li>
              We implement industry-standard security measures to protect your
              data.
            </li>
            <li>
              Your backed-up records are retained until
              you choose to delete your account.
            </li>
          </ul>

          <h2>6. Your Rights (Data Deletion)</h2>
          <p>
            You have the right to have your account and all associated data
            deleted at any time.
          </p>
          <ul>
            <li>
              <strong>How to request deletion</strong>: open{" "}
              <strong>Me</strong> &gt; <strong>Account &amp; backup</strong> &gt;{" "}
              <strong>Delete account</strong> in the App, which opens our
              deletion request form. Submit it from — or naming — the account
              you signed in with, so we can tell which data is yours. You can
              also open the form directly:{" "}
              <a
                href="https://docs.google.com/forms/d/e/1FAIpQLSfZIMLaBq5y_quj-E28Bx1dm9aW8XNk3BhvmP1ngLUchIgX3w/viewform"
                target="_blank"
                rel="noopener noreferrer"
              >
                deletion request form
              </a>
              . Requests are actioned manually by our team within 30 days.
            </li>
            <li>
              Once actioned, your records, photos and personal settings are
              permanently removed from our servers and cannot be recovered.
              Deleting the App removes the local copy on that device. If you
              never signed in, there is nothing on our servers to delete —
              deleting the App is enough.
            </li>
          </ul>

          <h2>7. Children&apos;s Privacy</h2>
          <p>
            The App is not intended for children under the age of 13, and we
            do not knowingly collect personal information from children.
          </p>

          <h2>8. Contact Us</h2>
          <p>
            If you have any questions regarding this Privacy Policy, please
            contact us at:
          </p>
          <ul>
            <li>
              <strong>Email</strong>:{" "}
              <a href="mailto:easylive1989@gmail.com">
                easylive1989@gmail.com
              </a>
            </li>
          </ul>
        </article>
      </main>
      <Footer d={d} homeHref="/en" />
    </>
  );
}
