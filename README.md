# Namwingwe TechRise

Website for [Namwingwe TechRise](https://namwingwe.org), a training and mentorship program in Kampala that helps Ugandan women build careers in tech. Courses cover web development, graphic design, UI/UX design and website design.

**Live site:** [namwingwe.org](https://namwingwe.org)

## What's in it

- Home page with programs, portfolio, testimonials and FAQ
- A page for each of the four courses
- Blog with student stories
- Contact form and newsletter signup, stored in Supabase

## Tech stack

React 18, TypeScript, Vite, Tailwind CSS, shadcn/ui, React Router, Framer Motion and Supabase.

## Run it locally

You need Node.js 20 or later (the deploy workflow uses 24).

```sh
git clone https://github.com/katekuehl/namwingwe.org.git
cd namwingwe.org
npm install
cp .env.example .env # then add your Supabase values
npm run dev # http://localhost:8080
```

| Variable | What it is |
|---|---|
| `VITE_SUPABASE_URL` | Supabase project URL |
| `VITE_SUPABASE_PUBLISHABLE_KEY` | Supabase publishable (anon) key |

Other scripts: `npm run build`, `npm run preview`, `npm run lint`, `npm run test`.

## Edit the content

Most text doesn't need a code change beyond these two files:

- `src/data/content.ts`: programs, testimonials, FAQ, contact details and social links
- `src/data/blogPosts.ts`: blog posts

Page sections are in `src/components/sections/` and course pages are in `src/pages/`.

## Database

Migrations are in `supabase/migrations/`. Apply them with `supabase db push`.

| Table | Purpose |
|---|---|
| `contact_submissions` | Contact form messages. Anyone can submit; only admins can read. |
| `newsletter_subscribers` | Newsletter signups. Anyone can submit; only admins can read. |
| `user_roles` | Who is an admin |

## Deployment

Every push to `main` builds the site and deploys it to GitHub Pages (`.github/workflows/deploy.yml`). The repo needs `VITE_SUPABASE_URL` and `VITE_SUPABASE_PUBLISHABLE_KEY` as Actions secrets. The custom domain is set in `public/CNAME`.

## Contact

namwingwetechrise@gmail.com · [Instagram](https://www.instagram.com/namwingwe_techrise/) · [LinkedIn](https://www.linkedin.com/in/namwingwe-techrise/)

## License

All rights reserved. This site was built for Namwingwe TechRise and is not open source. See [LICENSE](LICENSE).
